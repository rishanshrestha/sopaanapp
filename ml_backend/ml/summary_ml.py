from typing import List


def generate_professional_summary(
    full_name: str,
    target_role: str,
    skills: List[str],
    projects: List[str],
    experience: List[str],
) -> str:
    """Generate a concise, ATS-friendly professional summary from user profile data."""
    role = target_role.strip() or "Software Developer"
    skills_str = ", ".join([s.strip() for s in skills if s.strip()][:5]) or "modern software engineering"
    projects_str = ", ".join([p.strip() for p in projects if p.strip()][:2])
    exp_str = experience[0].strip() if experience else ""

    parts = [
        f"Results-driven {role} with hands-on experience in {skills_str}."
    ]
    if exp_str:
        parts.append(f"Background includes {exp_str}.")
    if projects_str:
        parts.append(f"Proven track record building {projects_str} with clean architecture and measurable impact.")
    else:
        parts.append("Passionate about writing maintainable code and delivering user-focused solutions.")

    return " ".join(parts)
