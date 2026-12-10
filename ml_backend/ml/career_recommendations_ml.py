from typing import Any, Dict, List


ROLE_PROFILES: Dict[str, Dict[str, Any]] = {
    "Backend Developer": {
        "skills": ["python", "flask", "django", "rest api", "docker", "firebase", "sql", "git"],
        "description": "Designs scalable APIs, databases, and server-side services.",
    },
    "Mobile Developer": {
        "skills": ["flutter", "dart", "firebase", "rest api", "state management", "git"],
        "description": "Builds cross-platform mobile apps with smooth UI and offline/cloud sync.",
    },
    "Data Scientist / AI": {
        "skills": ["python", "machine learning", "pandas", "sql", "tensorflow", "scikit-learn"],
        "description": "Develops predictive models, data pipelines, and AI-powered features.",
    },
    "Frontend Developer": {
        "skills": ["html", "css", "javascript", "react", "typescript", "git"],
        "description": "Crafts responsive, accessible web interfaces and interactive experiences.",
    },
}


def recommend_career_paths(
    projects: List[str], skills: List[str], target_role: str = ""
) -> List[Dict[str, Any]]:
    user_tokens = {s.strip().lower() for s in skills if s.strip()}
    project_text = " ".join(projects).lower()
    results: List[Dict[str, Any]] = []

    for role, profile in ROLE_PROFILES.items():
        req_skills: List[str] = profile["skills"]
        matched = [
            s for s in req_skills if s in user_tokens or s in project_text
        ]
        missing = [s for s in req_skills if s not in matched]
        score = int(round((len(matched) / max(len(req_skills), 1)) * 100))
        if target_role and target_role.strip().lower() in role.lower():
            score = min(100, score + 10)

        results.append(
            {
                "role": role,
                "matchScore": score,
                "description": profile["description"],
                "matchedSkills": matched,
                "missingSkills": missing[:4],
            }
        )

    results.sort(key=lambda r: r["matchScore"], reverse=True)
    return results
