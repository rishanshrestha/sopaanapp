import re
from typing import List, Dict, Any
from sklearn.feature_extraction.text import TfidfVectorizer
from sklearn.metrics.pairwise import cosine_similarity

# Standard Tech Role benchmarks with high-signal competencies
ROLE_BENCHMARKS = {
    "Full Stack Developer": (
        "full stack web development frontend backend react flutter vue angular node express "
        "django flask rest api responsive html css javascript typescript sql mongodb state management"
    ),
    "Backend Engineer": (
        "backend python django flask fastapi node express go java spring sql postgresql mysql "
        "nosql mongodb redis api system design microservices docker database query optimization security authentication jwt"
    ),
    "Frontend Engineer": (
        "frontend web ui ux mobile responsive react nextjs flutter vue html css tailwind javascript "
        "typescript state management redux getx web performance accessibility animations"
    ),
    "Mobile App Developer (Flutter/Android)": (
        "mobile android ios flutter dart state management getx bloc provider firebase cloud firestore "
        "auth native push notifications offline storage responsive ui play store app store apis"
    ),
    "Data Scientist / AI Engineer": (
        "data science machine learning deep learning python pandas numpy scikit-learn pytorch "
        "tensorflow nlp computer vision data preprocessing feature engineering model evaluation visualization analytics statistics"
    ),
    "DevOps & Cloud Engineer": (
        "devops cloud aws azure gcp docker kubernetes ci cd github actions terraform linux bash "
        "monitoring logging automation nginx infrastructure as code"
    )
}

SKILL_CATALOG = {
    "Python": ["python", "py"],
    "Flutter": ["flutter", "dart"],
    "React": ["react", "react.js", "reactjs", "next.js"],
    "Node.js": ["node", "node.js", "nodejs", "express"],
    "FastAPI": ["fastapi", "fast api"],
    "SQL / Database": ["sql", "mysql", "postgresql", "postgres", "sqlite", "database"],
    "MongoDB / NoSQL": ["mongodb", "nosql", "firebase firestore", "firestore"],
    "RESTful APIs": ["rest", "api", "apis", "endpoints", "json"],
    "Docker / Containers": ["docker", "container", "containers", "containerization"],
    "Machine Learning": ["machine learning", "ml", "ai", "scikit-learn", "deep learning", "nlp"],
    "Git / Version Control": ["git", "github", "gitlab"],
    "State Management": ["getx", "bloc", "provider", "redux"],
    "Cloud & Firebase": ["firebase", "aws", "gcp", "azure", "cloud"],
}

class ProjectCareerAnalyzer:
    def __init__(self):
        self.roles = list(ROLE_BENCHMARKS.keys())
        self.role_texts = list(ROLE_BENCHMARKS.values())
        self.vectorizer = TfidfVectorizer(stop_words='english', max_features=1000)
        self.role_matrix = self.vectorizer.fit_transform(self.role_texts)

    def extract_skills(self, text: str) -> List[str]:
        lower_text = text.lower()
        extracted = []
        for skill_name, aliases in SKILL_CATALOG.items():
            for alias in aliases:
                pattern = r'\b' + re.escape(alias) + r'\b'
                if re.search(pattern, lower_text):
                    extracted.append(skill_name)
                    break
        return extracted

    def convert_project_to_cv_evidence(self, project_text: str) -> Dict[str, Any]:
        """
        Parses raw user project text into strong, action-driven STAR CV evidence bullet points.
        """
        raw = project_text.strip()
        parts = [p.strip() for p in raw.split('—') if p.strip()]
        
        title = parts[0] if len(parts) > 0 else raw
        desc = parts[1] if len(parts) > 1 else ""
        link = ""
        
        # Check for URLs or parenthesized links
        url_match = re.search(r'(https?://[^\s)]+|\bgithub\.com/[^\s)]+)', raw)
        if url_match:
            link = url_match.group(0)

        # Detect tech stack
        detected_tech = self.extract_skills(raw)
        tech_str = ", ".join(detected_tech) if detected_tech else "Modern Software Engineering Tools"

        # Generate CV STAR Evidence Statements
        bullet_points = [
            f"Engineered **{title}** leveraging {tech_str} to deliver end-to-end functionality.",
            f"Architected modular components and implemented optimized workflows ensuring maintainability and clean structure.",
            f"Implemented best practices for testing, state management, and reliable data persistence."
        ]
        if desc:
            bullet_points.insert(1, f"Focused on {desc}, enhancing user efficiency and operational reliability.")

        return {
            "title": title,
            "tech_stack": detected_tech,
            "evidence_bullets": bullet_points,
            "demo_link": link
        }

    def analyze(self, projects: List[str], skills: List[str], target_role: str = "") -> Dict[str, Any]:
        combined_text = " ".join(projects) + " " + " ".join(skills)
        if not combined_text.strip():
            combined_text = target_role or "software developer computer science"

        user_vec = self.vectorizer.transform([combined_text])
        similarities = cosine_similarity(user_vec, self.role_matrix)[0]

        role_scores = []
        for role, sim in zip(self.roles, similarities):
            match_pct = int(min(98, max(30, sim * 120 + (len(projects) * 6))))
            role_scores.append({"role": role, "match_score": match_pct})

        role_scores.sort(key=lambda x: x["match_score"], reverse=True)
        top_role = role_scores[0]["role"]

        # Skills validated from user input
        validated_skills = self.extract_skills(combined_text)

        # Gap analysis based on top recommended role
        benchmark_target = ROLE_BENCHMARKS.get(top_role, "")
        recommended_additions = []
        for skill_name, aliases in SKILL_CATALOG.items():
            if skill_name not in validated_skills:
                for alias in aliases:
                    if alias in benchmark_target:
                        recommended_additions.append(skill_name)
                        break

        # Evidence conversion for all submitted projects
        cv_evidences = [self.convert_project_to_cv_evidence(p) for p in projects]

        return {
            "top_career_match": top_role,
            "readiness_score": role_scores[0]["match_score"],
            "all_role_matches": role_scores,
            "validated_skills": validated_skills,
            "skill_gaps": recommended_additions[:4],
            "cv_evidences": cv_evidences,
            "project_count": len(projects)
        }

    def generate_career_roadmap(
        self, projects: List[str], skills: List[str], target_role: str = ""
    ) -> Dict[str, Any]:
        analysis = self.analyze(projects, skills, target_role)
        score = int(round(analysis.get("readiness_score", 0)))
        role = target_role.strip() or analysis.get("top_career_match", "Software Engineer")
        gaps = analysis.get("skill_gaps", [])
        level = (
            "Job Ready"
            if score >= 80
            else "Intermediate"
            if score >= 60
            else "Foundation"
        )

        steps = [
            {
                "title": "Core Skills Alignment",
                "description": (
                    f"Strengthen core fundamentals for {role}"
                    + (f" (focus on: {', '.join(gaps[:2])})" if gaps else ".")
                ),
                "timeframe": "Weeks 1–2",
                "isCompleted": len(skills) >= 3 and len(gaps) == 0,
            },
            {
                "title": "Portfolio Project Depth",
                "description": "Build and document at least 2 end-to-end projects with measurable impact.",
                "timeframe": "Weeks 3–4",
                "isCompleted": len(projects) >= 2,
            },
            {
                "title": "Testing & Cloud Deployment",
                "description": "Add automated tests, CI/CD, and deploy a project to cloud infrastructure.",
                "timeframe": "Weeks 5–6",
                "isCompleted": False,
            },
            {
                "title": "Interview & CV Readiness",
                "description": f"Tailor your CV to {role} and practice system design & behavioural interviews.",
                "timeframe": "Weeks 7–8",
                "isCompleted": False,
            },
        ]

        return {
            "targetRole": role,
            "readinessScore": score,
            "readinessLevel": level,
            "steps": steps,
        }
