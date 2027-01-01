import base64
import time
import uuid
from typing import Any, Dict, List, Optional

import cv2
import numpy as np


_FACE_CASCADE = cv2.CascadeClassifier(
    cv2.data.haarcascades + "haarcascade_frontalface_default.xml"
)
_EYE_CASCADE = cv2.CascadeClassifier(
    cv2.data.haarcascades + "haarcascade_eye.xml"
)

# In-memory active session store (also persisted to Firestore on end)
_SESSIONS: Dict[str, Dict[str, Any]] = {}


def _decode_frame(image_b64: str) -> Optional[np.ndarray]:
    if not image_b64:
        return None
    if "," in image_b64:
        image_b64 = image_b64.split(",", 1)[1]
    try:
        raw = base64.b64decode(image_b64)
        arr = np.frombuffer(raw, dtype=np.uint8)
        return cv2.imdecode(arr, cv2.IMREAD_COLOR)
    except Exception:
        return None


def start_interview_session(
    user_id: str,
    target_role: str,
    category: str,
    skills: Optional[List[str]] = None,
) -> Dict[str, Any]:
    session_id = uuid.uuid4().hex[:12]
    first_q = generate_dynamic_question(
        target_role=target_role,
        category=category,
        difficulty="medium",
        asked_questions=[],
        last_answer="",
        last_score=None,
        skills=skills or [],
    )
    session = {
        "session_id": session_id,
        "user_id": user_id,
        "target_role": target_role or "Software Developer",
        "category": category or "All",
        "skills": skills or [],
        "difficulty": "medium",
        "started_at": time.time(),
        "questions": [first_q],
        "answers": [],
        "evaluations": [],
        "frames_analyzed": 0,
        "frames_with_face": 0,
        "frames_facing_camera": 0,
        "out_of_frame_events": 0,
        "multiple_face_events": 0,
        "head_movement_events": 0,
        "no_face_streak": 0,
        "max_no_face_streak": 0,
        "last_head_center": None,
        "report": None,
    }
    _SESSIONS[session_id] = session
    return {
        "session_id": session_id,
        "question": first_q,
        "difficulty": "medium",
        "question_number": 1,
    }


def analyze_video_frame(session_id: str, image_b64: str) -> Dict[str, Any]:
    session = _SESSIONS.get(session_id)
    frame = _decode_frame(image_b64)
    if frame is None:
        return {
            "face_detected": False,
            "face_count": 0,
            "out_of_frame": True,
            "multiple_faces": False,
            "camera_facing_label": "Frame Unavailable",
            "posture_stability": "Unknown",
            "face_visible_pct": session_pct(session, "frames_with_face"),
            "camera_facing_pct": session_pct(session, "frames_facing_camera"),
            "head_movement_events": session["head_movement_events"] if session else 0,
            "out_of_frame_events": session["out_of_frame_events"] if session else 0,
            "multiple_face_events": session["multiple_face_events"] if session else 0,
        }

    # Resize to low resolution for fast, non-blocking CPU processing
    h, w = frame.shape[:2]
    target_w = 320
    if w > target_w:
        scale = target_w / float(w)
        frame = cv2.resize(frame, (target_w, int(h * scale)))
        h, w = frame.shape[:2]

    gray = cv2.cvtColor(frame, cv2.COLOR_BGR2GRAY)
    faces = _FACE_CASCADE.detectMultiScale(
        gray, scaleFactor=1.15, minNeighbors=4, minSize=(40, 40)
    )

    face_count = len(faces)
    face_detected = face_count >= 1
    multiple_faces = face_count > 1
    out_of_frame = face_count == 0

    camera_facing = False
    camera_facing_label = "No Face in Frame"
    head_moved = False

    if face_detected:
        # Largest detected face
        x, y, fw, fh = max(faces, key=lambda f: f[2] * f[3])
        cx = (x + fw / 2.0) / max(w, 1)
        cy = (y + fh / 2.0) / max(h, 1)

        roi_gray = gray[y : y + fh, x : x + fw]
        eyes = _EYE_CASCADE.detectMultiScale(roi_gray, scaleFactor=1.1, minNeighbors=3)

        # Approximate camera-facing observation based on centering & eye visibility
        centered = 0.25 <= cx <= 0.75 and 0.2 <= cy <= 0.8
        if centered and len(eyes) >= 1:
            camera_facing = True
            camera_facing_label = "Facing Camera (Approx.)"
        elif centered:
            camera_facing = True
            camera_facing_label = "Centered in Frame"
        else:
            camera_facing_label = "Angled / Off-Center"

        if session is not None:
            prev = session.get("last_head_center")
            if prev is not None:
                dist = ((cx - prev[0]) ** 2 + (cy - prev[1]) ** 2) ** 0.5
                if dist > 0.08:
                    head_moved = True
                    session["head_movement_events"] += 1
            session["last_head_center"] = (cx, cy)

    if session is not None:
        session["frames_analyzed"] += 1
        if face_detected:
            session["frames_with_face"] += 1
            session["no_face_streak"] = 0
        else:
            session["out_of_frame_events"] += 1
            session["no_face_streak"] += 1
            session["max_no_face_streak"] = max(
                session["max_no_face_streak"], session["no_face_streak"]
            )
        if camera_facing:
            session["frames_facing_camera"] += 1
        if multiple_faces:
            session["multiple_face_events"] += 1

        total = max(session["frames_analyzed"], 1)
        move_ratio = session["head_movement_events"] / total
        posture_stability = (
            "Steady"
            if move_ratio < 0.2
            else ("Moderate Movement" if move_ratio < 0.45 else "Frequent Movement")
        )
    else:
        posture_stability = "Steady" if face_detected else "Unavailable"

    return {
        "face_detected": face_detected,
        "face_count": int(face_count),
        "out_of_frame": out_of_frame,
        "multiple_faces": multiple_faces,
        "head_moved": head_moved,
        "camera_facing": camera_facing,
        "camera_facing_label": camera_facing_label,
        "posture_stability": posture_stability,
        "face_visible_pct": session_pct(session, "frames_with_face"),
        "camera_facing_pct": session_pct(session, "frames_facing_camera"),
        "head_movement_events": session["head_movement_events"] if session else 0,
        "out_of_frame_events": session["out_of_frame_events"] if session else 0,
        "multiple_face_events": session["multiple_face_events"] if session else 0,
    }


def session_pct(session: Optional[Dict[str, Any]], key: str) -> int:
    if not session or session.get("frames_analyzed", 0) == 0:
        return 0
    return round((session.get(key, 0) / session["frames_analyzed"]) * 100)


def evaluate_answer_ai(
    session_id: Optional[str],
    question: Dict[str, Any],
    answer_text: str,
) -> Dict[str, Any]:
    text = (answer_text or "").strip()
    lower = text.lower()
    words = [w for w in text.split() if w]
    word_count = len(words)

    key_points = [str(k).lower() for k in question.get("expected_key_points", [])]
    matched_kp = sum(1 for k in key_points if k in lower)
    kp_ratio = (matched_kp / len(key_points)) if key_points else 0.5

    structure_words = [
        "because", "therefore", "first", "then", "finally",
        "situation", "task", "action", "result", "implemented", "improved",
    ]
    structure_hits = sum(1 for w in structure_words if w in lower)

    technical_score = min(98, max(35, round(45 + kp_ratio * 45 + min(word_count, 80) * 0.1)))
    relevance_score = min(98, max(35, round(45 + kp_ratio * 48)))
    completeness_score = min(98, max(30, round(35 + min(word_count, 100) * 0.55)))
    clarity_score = min(98, max(40, round(50 + min(structure_hits, 5) * 6 + (15 if 30 <= word_count <= 180 else 5))))
    problem_solving_score = min(98, max(35, round((technical_score + clarity_score) / 2)))

    if word_count < 8:
        technical_score = min(technical_score, 40)
        relevance_score = min(relevance_score, 40)
        completeness_score = min(completeness_score, 35)

    overall = round(
        (technical_score + relevance_score + completeness_score + clarity_score + problem_solving_score) / 5
    )

    strengths: List[str] = []
    improvements: List[str] = []
    if word_count >= 30:
        strengths.append("Provided a substantive response with helpful context.")
    else:
        improvements.append("Expand your answer with more concrete technical or project details.")

    if matched_kp >= 1:
        strengths.append("Addressed key concepts relevant to the question.")
    elif key_points:
        improvements.append(f"Consider covering: {', '.join(key_points[:3])}.")

    if structure_hits >= 2:
        strengths.append("Clear logical flow and structured explanation.")
    else:
        improvements.append("Use the STAR method (Situation, Task, Action, Result) for clearer structure.")

    result = {
        "question_id": question.get("id", ""),
        "question_text": question.get("question_text", ""),
        "category": question.get("category", "Technical"),
        "answer_text": text,
        "overall_score": overall,
        "technical_score": technical_score,
        "relevance_score": relevance_score,
        "completeness_score": completeness_score,
        "clarity_score": clarity_score,
        "problem_solving_score": problem_solving_score,
        "strengths": strengths,
        "improvements": improvements,
        "explanation": (
            f"Scored {overall}/100 based on technical accuracy ({technical_score}), "
            f"relevance ({relevance_score}), clarity ({clarity_score}), and completeness ({completeness_score})."
        ),
    }

    if session_id and session_id in _SESSIONS:
        _SESSIONS[session_id]["answers"].append(text)
        _SESSIONS[session_id]["evaluations"].append(result)

    return result


def generate_dynamic_question(
    target_role: str,
    category: str,
    difficulty: str,
    asked_questions: List[str],
    last_answer: str = "",
    last_score: Optional[int] = None,
    skills: Optional[List[str]] = None,
) -> Dict[str, Any]:
    role = (target_role or "Software Developer").strip()
    cat = (category or "Technical").strip()
    asked_set = {q.strip().lower() for q in asked_questions}

    # Adaptive difficulty adjustment
    next_diff = difficulty or "medium"
    if last_score is not None:
        if last_score >= 80:
            next_diff = "hard" if next_diff == "medium" else ("medium" if next_diff == "easy" else "hard")
        elif last_score < 50:
            next_diff = "easy" if next_diff == "medium" else ("medium" if next_diff == "hard" else "easy")

    # Follow-up if candidate mentioned a concrete technology/topic
    lower_ans = (last_answer or "").lower()
    follow_up_candidates: List[Dict[str, Any]] = []
    for tech in (skills or []) + ["api", "database", "cache", "docker", "testing", "firebase", "flutter", "python"]:
        if tech.lower() in lower_ans:
            q_text = (
                f"You mentioned {tech} in your previous response. "
                f"What specific trade-off or challenge did you encounter while using {tech} as a {role}?"
            )
            if q_text.lower() not in asked_set:
                follow_up_candidates.append({
                    "id": f"dyn_{uuid.uuid4().hex[:6]}",
                    "question_text": q_text,
                    "category": "Technical",
                    "difficulty": next_diff,
                    "expected_key_points": [tech.lower(), "trade-off", "solution", "result"],
                })
                break

    pool: List[Dict[str, Any]] = [
        {
            "id": "dyn_tech_1",
            "question_text": f"For a {role} role, how would you design a scalable architecture and handle bottlenecks under heavy load?",
            "category": "Technical",
            "difficulty": next_diff,
            "expected_key_points": ["scalability", "caching", "database", "latency"],
        },
        {
            "id": "dyn_beh_1",
            "question_text": "Tell me about a time you faced a tight deadline or conflicting priorities. Use the STAR method to explain your approach.",
            "category": "Behavioral",
            "difficulty": next_diff,
            "expected_key_points": ["situation", "task", "action", "result"],
        },
        {
            "id": "dyn_sit_1",
            "question_text": f"Imagine a critical production bug is reported right before a release in your {role} project. Walk me through your step-by-step response.",
            "category": "Situational",
            "difficulty": next_diff,
            "expected_key_points": ["reproduce", "logs", "rollback", "fix", "test"],
        },
        {
            "id": "dyn_ps_1",
            "question_text": f"Describe the most complex problem you solved in a recent {role} project and how you validated the solution.",
            "category": "Problem-Solving",
            "difficulty": next_diff,
            "expected_key_points": ["problem", "approach", "testing", "outcome"],
        },
        {
            "id": "dyn_beh_2",
            "question_text": "Describe a situation where you received critical feedback on your work. How did you respond and what changed?",
            "category": "Behavioral",
            "difficulty": next_diff,
            "expected_key_points": ["feedback", "action", "improvement", "result"],
        },
    ]

    candidates = follow_up_candidates + [
        q for q in pool
        if q["question_text"].lower() not in asked_set
        and (cat == "All" or q["category"].lower() == cat.lower())
    ]
    if not candidates:
        candidates = [q for q in pool if q["question_text"].lower() not in asked_set]
    if not candidates:
        candidates = [{
            "id": f"dyn_{uuid.uuid4().hex[:6]}",
            "question_text": f"What measurable impact are you most proud of delivering in your {role} work so far?",
            "category": cat if cat != "All" else "Behavioral",
            "difficulty": next_diff,
            "expected_key_points": ["impact", "metrics", "action", "result"],
        }]

    return candidates[0]


def finalize_interview_session(session_id: str) -> Dict[str, Any]:
    session = _SESSIONS.get(session_id)
    if not session:
        return {"error": "Session not found"}

    evals = session.get("evaluations", [])
    duration_sec = max(1, int(time.time() - session.get("started_at", time.time())))

    if evals:
        overall = round(sum(e["overall_score"] for e in evals) / len(evals))
        tech = round(sum(e["technical_score"] for e in evals) / len(evals))
        comm = round(sum(e["clarity_score"] for e in evals) / len(evals))
        rel = round(sum(e["relevance_score"] for e in evals) / len(evals))
        ps = round(sum(e["problem_solving_score"] for e in evals) / len(evals))
    else:
        overall = tech = comm = rel = ps = 0

    strengths = list({s for e in evals for s in e.get("strengths", [])})
    improvements = list({i for e in evals for i in e.get("improvements", [])})

    # Keep video-derived observations strictly separate from answer-quality scores
    video_observations = {
        "note": "Approximate camera and movement observations only; not a psychological or honesty assessment.",
        "frames_analyzed": session["frames_analyzed"],
        "face_visible_pct": session_pct(session, "frames_with_face"),
        "camera_facing_pct": session_pct(session, "frames_facing_camera"),
        "head_movement_events": session["head_movement_events"],
        "out_of_frame_events": session["out_of_frame_events"],
        "multiple_face_events": session["multiple_face_events"],
        "longest_no_face_streak": session["max_no_face_streak"],
    }

    report = {
        "session_id": session_id,
        "target_role": session["target_role"],
        "category": session["category"],
        "duration_seconds": duration_sec,
        "overall_score": overall,
        "technical_score": tech,
        "communication_score": comm,
        "relevance_score": rel,
        "problem_solving_score": ps,
        "question_feedback": evals,
        "strengths": strengths,
        "areas_for_improvement": improvements,
        "recommended_topics": [
            f"Core {session['target_role']} system design",
            "STAR behavioral storytelling",
            "Quantifying project outcomes",
        ],
        "video_observations": video_observations,
    }
    session["report"] = report
    return report


def get_session(session_id: str) -> Optional[Dict[str, Any]]:
    return _SESSIONS.get(session_id)
