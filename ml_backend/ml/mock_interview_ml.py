from typing import Any, Dict, List


_ROLE_QUESTIONS: Dict[str, List[str]] = {
    "backend developer": [
        "How do you design a RESTful API for high traffic and clean error handling?",
        "Explain the difference between SQL indexing and caching, and when to use each.",
        "How do you secure authentication and sensitive user data in a backend service?",
    ],
    "flutter developer": [
        "Explain how state management works in Flutter and how you choose an approach.",
        "How do you optimize ListView performance and avoid unnecessary widget rebuilds?",
        "How do you structure a Flutter app with Firebase and REST APIs cleanly?",
    ],
    "ai engineer": [
        "How do you evaluate a machine learning model beyond simple accuracy?",
        "Explain overfitting and three practical ways to prevent it.",
        "How would you deploy a Python ML model for low-latency mobile app inference?",
    ],
}


def generate_interview_questions(target_role: str, skills: List[str]) -> List[str]:
    role_key = (target_role or "").strip().lower()
    questions = _ROLE_QUESTIONS.get(role_key)
    if not questions:
        for key, qs in _ROLE_QUESTIONS.items():
            if key in role_key or any(w in role_key for w in key.split()):
                questions = qs
                break
    if not questions:
        questions = [
            f"Tell me about a challenging {target_role or 'software'} project you built.",
            "How do you debug a difficult issue in production or testing?",
            "How do you collaborate with a team to deliver features on time?",
        ]

    if skills:
        top_skill = skills[0]
        questions = list(questions) + [
            f"Describe how you have applied {top_skill} in a real project."
        ]
    return questions


def evaluate_interview_answers(
    target_role: str,
    qa_list: List[Dict[str, str]],
) -> Dict[str, Any]:
    answered = [qa for qa in qa_list if str(qa.get("answer", "")).strip()]
    if not answered:
        return {
            "score": 0,
            "feedback": "Please answer at least one question to get AI feedback.",
            "strengths": [],
            "improvements": ["Provide concrete examples and measurable outcomes."],
        }

    total_words = sum(len(str(qa.get("answer", "")).split()) for qa in answered)
    avg_words = total_words / len(answered)
    completion_score = (len(answered) / max(len(qa_list), 1)) * 60
    depth_score = min(40, (avg_words / 25) * 40)
    score = min(100, round(completion_score + depth_score))

    strengths = [f"Answered {len(answered)} of {len(qa_list)} {target_role or 'interview'} questions."]
    if avg_words >= 15:
        strengths.append("Good explanation depth in your responses.")

    improvements: List[str] = []
    if avg_words < 15:
        improvements.append("Expand your answers with specific technical details and results.")
    if len(answered) < len(qa_list):
        improvements.append("Complete all interview questions for a higher readiness score.")
    if not improvements:
        improvements.append("Great responses! Practice concise 60-second delivery.")

    return {
        "score": score,
        "feedback": f"Mock interview completed for {target_role or 'Software Role'} with a score of {score}%.",
        "strengths": strengths,
        "improvements": improvements,
    }
