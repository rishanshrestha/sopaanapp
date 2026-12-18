from typing import Any, Dict, List


_ROLE_SKILLS: Dict[str, List[str]] = {
    "backend developer": ["python", "sql", "rest api", "docker", "git", "unit testing"],
    "frontend developer": ["html", "css", "javascript", "react", "typescript", "git"],
    "flutter developer": ["flutter", "dart", "firebase", "rest api", "state management", "git"],
    "ai engineer": ["python", "machine learning", "deep learning", "pytorch", "tensorflow", "sql"],
    "data scientist": ["python", "sql", "pandas", "machine learning", "statistics", "visualization"],
}


def analyze_uploaded_cv(
    cv_data: Dict[str, Any],
    skills: List[str],
    projects: List[str],
    target_role: str,
) -> Dict[str, Any]:
    """Compute readiness score, skill matches/gaps, and recommendations for an uploaded CV."""
    normalized_skills = {s.strip().lower(): s.strip() for s in skills if s.strip()}
    role_key = (target_role or "").strip().lower()

    expected = _ROLE_SKILLS.get(role_key)
    if not expected:
        for key, reqs in _ROLE_SKILLS.items():
            if key in role_key or any(w in role_key for w in key.split()):
                expected = reqs
                break
    if not expected:
        expected = ["python", "git", "sql", "rest api", "problem solving"]

    matched = [req for req in expected if req in normalized_skills]
    missing = [req for req in expected if req not in normalized_skills]

    skill_score = (len(matched) / len(expected)) * 70 if expected else 0
    project_bonus = min(len(projects), 3) * 10
    readiness_score = min(100, round(skill_score + project_bonus))

    recommendations: List[str] = []
    if missing:
        recommendations.append(f"Add or learn missing skills: {', '.join(missing[:3])}.")
    if len(projects) < 2:
        recommendations.append("Include at least 2 concrete projects with measurable outcomes.")
    if not cv_data.get("url"):
        recommendations.append("Attach a public PDF/Drive link so recruiters and admins can view it.")
    if not recommendations:
        recommendations.append("Strong CV! Tailor your summary to highlight your top projects.")

    return {
        "readiness_score": readiness_score,
        "matched_skills": matched,
        "missing_skills": missing,
        "recommendations": recommendations,
        "project_count": len(projects),
    }
