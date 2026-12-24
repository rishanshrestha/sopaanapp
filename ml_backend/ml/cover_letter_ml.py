from typing import List


def generate_cover_letter(
    full_name: str,
    job_title: str,
    company: str,
    skills: List[str],
    projects: List[str],
    tone: str = "Professional",
) -> str:
    """Generate a tailored AI cover letter from user skills, projects, and target job."""
    name = full_name.strip() or "Candidate"
    role = job_title.strip() or "Software Developer"
    org = company.strip() or "your organization"
    skills_str = ", ".join([s.strip() for s in skills if s.strip()][:5]) or "software development and problem solving"
    projects_str = ", ".join([p.strip() for p in projects if p.strip()][:2]) or "real-world technical projects"

    tone_lower = (tone or "professional").strip().lower()
    if tone_lower == "enthusiastic":
        opening = (
            f"I am thrilled to apply for the {role} position at {org}! "
            f"With hands-on experience in {skills_str}, I am eager to bring my energy and builder mindset to your team."
        )
    elif tone_lower == "concise":
        opening = (
            f"I am applying for the {role} role at {org}. "
            f"My core strengths include {skills_str}."
        )
    else:
        opening = (
            f"I am writing to express my strong interest in the {role} position at {org}. "
            f"With a solid foundation in {skills_str}, I am confident in my ability to contribute effectively to your team."
        )

    body = (
        f"Through my work on {projects_str}, I have developed practical experience designing, building, and delivering "
        f"reliable solutions. I thrive in collaborative environments where clean engineering and measurable impact matter."
    )

    closing = (
        f"Thank you for considering my application for the {role} role at {org}. "
        f"I welcome the opportunity to discuss how my background aligns with your goals.\n\n"
        f"Sincerely,\n{name}"
    )

    return f"Dear Hiring Manager,\n\n{opening}\n\n{body}\n\n{closing}"
