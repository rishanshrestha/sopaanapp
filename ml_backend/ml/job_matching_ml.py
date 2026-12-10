from typing import Any, Dict, List

DOMAIN_KEYWORDS: Dict[str, List[str]] = {
    "Frontend / Flutter": ["flutter", "dart", "react", "html", "css", "javascript", "typescript", "ui", "ux", "figma"],
    "Backend / Firebase": ["python", "flask", "django", "node.js", "nodejs", "firebase", "sql", "rest api", "docker", "fastapi"],
    "AI / Machine Learning": ["python", "machine learning", "ml", "ai", "tensorflow", "pytorch", "scikit-learn", "pandas", "nlp", "data"],
}


def compute_job_matches(
    user_skills: List[str],
    opportunities: List[Dict[str, Any]],
    target_role: str = "",
) -> List[Dict[str, Any]]:
    user_set = {s.strip().lower() for s in user_skills if s.strip()}
    target_lower = target_role.strip().lower()
    results: List[Dict[str, Any]] = []

    for item in opportunities:
        req_skills = [str(s).strip() for s in (item.get("skills") or []) if str(s).strip()]
        req_lower = [s.lower() for s in req_skills]

        matched = [s for s in req_skills if s.lower() in user_set]
        missing = [s for s in req_skills if s.lower() not in user_set]

        if req_lower:
            score = int(round((len(matched) / len(req_lower)) * 100))
        else:
            title_desc = f"{item.get('title', '')} {item.get('description', '')}".lower()
            hits = sum(1 for u in user_set if u in title_desc)
            score = min(95, 40 + hits * 15) if user_set else 50

        if target_lower and target_lower in str(item.get("title", "")).lower():
            score = min(100, score + 10)

        domain = "General"
        combined = f"{item.get('title', '')} {' '.join(req_lower)}".lower()
        for dom, kws in DOMAIN_KEYWORDS.items():
            if any(k in combined for k in kws):
                domain = dom
                break

        results.append({
            **item,
            "matchScore": score,
            "domain": domain,
            "matchedSkills": matched,
            "missingSkills": missing,
        })

    results.sort(key=lambda r: r["matchScore"], reverse=True)
    return results
