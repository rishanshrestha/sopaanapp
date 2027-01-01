from fastapi import HTTPException
import os
import json
import uuid
from typing import Any, Dict, List, Optional
from fastapi import FastAPI, Request, Form, Response
from fastapi.responses import HTMLResponse, RedirectResponse, JSONResponse
from pydantic import BaseModel

from ml.ml_engine import ProjectCareerAnalyzer
from ml.career_recommendations_ml import recommend_career_paths
from ml.job_matching_ml import compute_job_matches
from firebase_service import firebase_manager, PROJECT_ID

app = FastAPI(title="Sopaan AI Project-to-Career & Admin Panel", version="2.1.0")

analyzer = ProjectCareerAnalyzer()

# Admin Credentials (Configurable via env or defaults)
ADMIN_USERNAME = os.environ.get("SOPAAN_ADMIN_USER", "admin")
ADMIN_PASSWORD = os.environ.get("SOPAAN_ADMIN_PASS", "sopaan2026")

# In-memory active admin sessions
active_sessions = set()

def is_authenticated(request: Request) -> bool:
    session_id = request.cookies.get("sopaan_admin_session")
    return session_id in active_sessions

# API Models
class AnalysisRequest(BaseModel):
    user_id: Optional[str] = "guest"
    target_role: Optional[str] = ""
    projects: List[str] = []
    skills: List[str] = []

class ConvertCVRequest(BaseModel):
    projects: List[str] = []

class SyncProfileRequest(BaseModel):
    uid: str
    displayName: Optional[str] = ""
    email: Optional[str] = ""
    phone: Optional[str] = ""
    location: Optional[str] = ""
    targetRole: Optional[str] = ""
    bio: Optional[str] = ""
    educationItems: Optional[List[str]] = []
    experience: Optional[List[str]] = []
    certifications: Optional[List[str]] = []
    skills: Optional[List[str]] = []
    projects: Optional[List[str]] = []

# --- Public API Endpoints (For Flutter App) ---
@app.post("/api/sync-profile")
async def sync_profile(req: SyncProfileRequest):
    """
    Receives live profile data from the Flutter mobile app and saves it directly
    into the Admin Panel storage and Firestore.
    """
    data = req.dict()
    firebase_manager.save_user_profile(req.uid, data)
    print(f"[Mobile Sync] Received and saved profile for {req.displayName or req.uid} ({len(req.projects)} projects)")
    return {"status": "success", "message": "Profile synced to admin panel"}
@app.post("/api/analyze-career")
async def analyze_career(req: AnalysisRequest):
    result = analyzer.analyze(req.projects, req.skills, req.target_role)
    if req.user_id and req.user_id != "guest":
        firebase_manager.save_user_profile(
            req.user_id,
            {
                "aiCareerAnalysis": result,
                "skills": req.skills,
                "projects": req.projects,
                "targetRole": req.target_role,
            },
        )
    return {
        "status": "success",
        "user_id": req.user_id,
        "analysis": result
    }

@app.post("/api/analyze-profile")
async def analyze_profile(payload: Dict[str, Any]):
    user_id = str(payload.get("user_id") or "guest")
    target_role = str(payload.get("target_role") or "")
    raw_skills = payload.get("skills") or []
    skill_names = [
        str(s.get("name", "")) if isinstance(s, dict) else str(s)
        for s in raw_skills
    ]
    skill_names = [s for s in skill_names if s]

    result = analyzer.analyze([], skill_names, target_role)
    if user_id and user_id != "guest":
        firebase_manager.save_user_profile(
            user_id,
            {
                "skillGapAnalysis": result,
                "skills": skill_names,
                "targetRole": target_role,
            },
        )
    return {
        "status": "success",
        "user_id": user_id,
        "top_role": result.get("top_career_match", target_role or "Backend Developer"),
        "readiness_score": result.get("readiness_score", 0),
        "skill_gaps": result.get("skill_gaps", []),
        "validated_skills": result.get("validated_skills", []),
    }

@app.post("/api/career-roadmap")
async def career_roadmap(req: AnalysisRequest):
    roadmap = analyzer.generate_career_roadmap(req.projects, req.skills, req.target_role)
    if req.user_id and req.user_id != "guest":
        firebase_manager.save_user_profile(
            req.user_id,
            {
                "careerRoadmap": roadmap,
                "showCareerRoadmap": True,
            },
        )
    return {
        "status": "success",
        "user_id": req.user_id,
        "roadmap": roadmap,
    }

@app.post("/api/career-recommendations")
async def career_recommendations(req: AnalysisRequest):
    recommendations = recommend_career_paths(
        req.projects, req.skills, req.target_role or ""
    )
    if req.user_id and req.user_id != "guest":
        firebase_manager.save_user_profile(
            req.user_id,
            {
                "careerRecommendations": recommendations,
                "skills": req.skills,
                "projects": req.projects,
                "targetRole": req.target_role,
            },
        )
    return {
        "status": "success",
        "user_id": req.user_id,
        "recommendations": recommendations,
    }

@app.post("/admin/user/{user_id}/toggle-roadmap")
async def toggle_user_roadmap(user_id: str, show: bool = True):
    firebase_manager.save_user_profile(user_id, {"showCareerRoadmap": show})
    return {"status": "success", "user_id": user_id, "showCareerRoadmap": show}

@app.post("/admin/user/{user_id}/toggle-roadmap-form")
async def toggle_user_roadmap_form(user_id: str, show: bool = Form(True)):
    firebase_manager.save_user_profile(user_id, {"showCareerRoadmap": show})
    return RedirectResponse(url=f"/admin/user/{user_id}", status_code=303)

@app.post("/admin/user/{user_id}/add-roadmap-step")
async def add_roadmap_step(
    user_id: str,
    title: str = Form(...),
    description: str = Form(...),
    timeframe: str = Form("Weeks 1–2"),
):
    user = firebase_manager.get_user_by_id(user_id) or {}
    roadmap = user.get("careerRoadmap")
    if not isinstance(roadmap, dict):
        roadmap = analyzer.generate_career_roadmap(
            user.get("projects", []),
            user.get("skills", []),
            user.get("targetRole", ""),
        )
    steps = list(roadmap.get("steps", []))
    steps.append({
        "title": title.strip(),
        "description": description.strip(),
        "timeframe": timeframe.strip() or "Weeks 1–2",
        "isCompleted": False,
    })
    roadmap["steps"] = steps
    firebase_manager.save_user_profile(
        user_id, {"careerRoadmap": roadmap, "showCareerRoadmap": True}
    )
    return RedirectResponse(url=f"/admin/user/{user_id}", status_code=303)

@app.post("/admin/user/{user_id}/update-roadmap-step")
async def update_roadmap_step(
    user_id: str,
    step_index: int = Form(...),
    title: str = Form(...),
    description: str = Form(...),
    timeframe: str = Form("Weeks 1–2"),
    is_completed: Optional[str] = Form(None),
):
    user = firebase_manager.get_user_by_id(user_id) or {}
    roadmap = user.get("careerRoadmap")
    if not isinstance(roadmap, dict):
        roadmap = analyzer.generate_career_roadmap(
            user.get("projects", []),
            user.get("skills", []),
            user.get("targetRole", ""),
        )
    steps = list(roadmap.get("steps", []))
    if 0 <= step_index < len(steps):
        steps[step_index] = {
            "title": title.strip(),
            "description": description.strip(),
            "timeframe": timeframe.strip() or "Weeks 1–2",
            "isCompleted": is_completed == "on",
        }
        roadmap["steps"] = steps
        firebase_manager.save_user_profile(user_id, {"careerRoadmap": roadmap})
    return RedirectResponse(url=f"/admin/user/{user_id}", status_code=303)

@app.post("/admin/user/{user_id}/delete-roadmap-step")
async def delete_roadmap_step(user_id: str, step_index: int = Form(...)):
    user = firebase_manager.get_user_by_id(user_id) or {}
    roadmap = user.get("careerRoadmap")
    if isinstance(roadmap, dict):
        steps = list(roadmap.get("steps", []))
        if 0 <= step_index < len(steps):
            steps.pop(step_index)
            roadmap["steps"] = steps
            firebase_manager.save_user_profile(user_id, {"careerRoadmap": roadmap})
    return RedirectResponse(url=f"/admin/user/{user_id}", status_code=303)

@app.post("/admin/user/{user_id}/add-career-recommendation")
async def add_career_recommendation(
    user_id: str,
    roleTitle: str = Form(...),
    category: str = Form("General Tech"),
    matchScore: int = Form(75),
    description: str = Form(""),
):
    user = firebase_manager.get_user_by_id(user_id) or {}
    recs = list(user.get("careerRecommendations") or [])
    recs.append({
        "id": str(uuid.uuid4())[:8],
        "roleTitle": roleTitle.strip(),
        "category": category.strip(),
        "matchScore": max(0, min(100, matchScore)),
        "description": description.strip(),
        "matchingSkills": [],
        "missingSkills": [],
        "roadmapSteps": [],
    })
    firebase_manager.save_user_profile(user_id, {"careerRecommendations": recs})
    return RedirectResponse(url=f"/admin/user/{user_id}", status_code=303)

@app.post("/admin/user/{user_id}/update-career-recommendation")
async def update_career_recommendation(
    user_id: str,
    rec_index: int = Form(...),
    roleTitle: str = Form(...),
    category: str = Form("General Tech"),
    matchScore: int = Form(75),
    description: str = Form(""),
):
    user = firebase_manager.get_user_by_id(user_id) or {}
    recs = list(user.get("careerRecommendations") or [])
    if 0 <= rec_index < len(recs):
        recs[rec_index]["roleTitle"] = roleTitle.strip()
        recs[rec_index]["category"] = category.strip()
        recs[rec_index]["matchScore"] = max(0, min(100, matchScore))
        recs[rec_index]["description"] = description.strip()
        firebase_manager.save_user_profile(user_id, {"careerRecommendations": recs})
    return RedirectResponse(url=f"/admin/user/{user_id}", status_code=303)

@app.post("/admin/user/{user_id}/delete-career-recommendation")
async def delete_career_recommendation(user_id: str, rec_index: int = Form(...)):
    user = firebase_manager.get_user_by_id(user_id) or {}
    recs = list(user.get("careerRecommendations") or [])
    if 0 <= rec_index < len(recs):
        recs.pop(rec_index)
        firebase_manager.save_user_profile(user_id, {"careerRecommendations": recs})
    return RedirectResponse(url=f"/admin/user/{user_id}", status_code=303)

@app.post("/api/convert-to-cv-evidence")
async def convert_to_cv(req: ConvertCVRequest):
    evidences = [analyzer.convert_project_to_cv_evidence(p) for p in req.projects]
    return {
        "status": "success",
        "evidences": evidences
    }

# --- Authentication Routes ---
@app.get("/login", response_class=HTMLResponse)
async def login_page(request: Request, error: Optional[str] = None):
    if is_authenticated(request):
        return RedirectResponse(url="/", status_code=303)

    error_banner = ""
    if error:
        error_banner = """
        <div class="mb-4 p-3 bg-red-50 border border-red-200 text-red-700 text-xs font-semibold rounded-xl flex items-center space-x-2">
            <span>&bull;</span>
            <span>Invalid username or password. Please try again.</span>
        </div>
        """

    html = f"""
    <!DOCTYPE html>
    <html lang="en">
    <head>
        <meta charset="UTF-8">
        <meta name="viewport" content="width=device-width, initial-scale=1.0">
        <title>Sopaan Admin Login</title>
        <script src="https://cdn.tailwindcss.com"></script>
        <link href="https://fonts.googleapis.com/css2?family=Plus+Jakarta+Sans:wght@400;500;600;700;800&display=swap" rel="stylesheet">
        <style>body {{ font-family: 'Plus Jakarta Sans', sans-serif; }}</style>
    </head>
    <body class="bg-slate-900 min-h-screen flex items-center justify-center p-4">
        <div class="max-w-md w-full bg-white rounded-3xl p-8 shadow-2xl border border-slate-800">
            <!-- Brand -->
            <div class="text-center mb-8">
                <div class="w-14 h-14 mx-auto rounded-2xl bg-gradient-to-tr from-teal-400 to-indigo-600 flex items-center justify-center text-white font-extrabold text-2xl shadow-lg mb-4">
                    S
                </div>
                <h1 class="text-2xl font-black text-slate-900">Sopaan Admin Portal</h1>
                <p class="text-xs text-slate-500 font-medium mt-1">Sign in to manage Firebase profiles & ML models</p>
            </div>

            {error_banner}

            <form action="/login" method="POST" class="space-y-4">
                <div>
                    <label class="block text-xs font-bold uppercase tracking-wider text-slate-600 mb-1.5">Username</label>
                    <input type="text" name="username" required placeholder="admin" value="admin"
                        class="w-full px-4 py-3 rounded-xl border border-slate-200 text-sm font-medium focus:ring-2 focus:ring-teal-500 focus:border-teal-500 outline-none transition bg-slate-50">
                </div>
                <div>
                    <label class="block text-xs font-bold uppercase tracking-wider text-slate-600 mb-1.5">Password</label>
                    <input type="password" name="password" required placeholder="••••••••" value="sopaan2026"
                        class="w-full px-4 py-3 rounded-xl border border-slate-200 text-sm font-medium focus:ring-2 focus:ring-teal-500 focus:border-teal-500 outline-none transition bg-slate-50">
                </div>
                <button type="submit"
                    class="w-full py-3.5 bg-slate-900 hover:bg-teal-600 text-white font-bold text-sm rounded-xl shadow-lg hover:shadow-teal-500/20 transition duration-200 mt-2">
                    Sign In to Dashboard &rarr;
                </button>
            </form>

            <div class="mt-6 pt-6 border-t border-slate-100 text-center">
                <p class="text-[11px] text-slate-400 font-medium">Default Credentials: <span class="font-bold text-slate-600">admin</span> / <span class="font-bold text-slate-600">sopaan2026</span></p>
            </div>
        </div>
    </body>
    </html>
    """
    return HTMLResponse(content=html)

@app.post("/login")
async def do_login(response: Response, username: str = Form(...), password: str = Form(...)):
    if username == ADMIN_USERNAME and password == ADMIN_PASSWORD:
        session_id = str(uuid.uuid4())
        active_sessions.add(session_id)
        resp = RedirectResponse(url="/", status_code=303)
        resp.set_cookie(key="sopaan_admin_session", value=session_id, httponly=True, max_age=86400)
        return resp
    return RedirectResponse(url="/login?error=1", status_code=303)

@app.get("/logout")
async def do_logout(request: Request, response: Response):
    session_id = request.cookies.get("sopaan_admin_session")
    if session_id in active_sessions:
        active_sessions.remove(session_id)
    resp = RedirectResponse(url="/login", status_code=303)
    resp.delete_cookie("sopaan_admin_session")
    return resp

# --- Python Web Admin Dashboard ---
@app.get("/", response_class=HTMLResponse)
async def admin_dashboard(request: Request):
    if not is_authenticated(request):
        return RedirectResponse(url="/login", status_code=303)

    users = firebase_manager.get_users()
    conn_status = "Connected to Firestore" if firebase_manager.is_connected else "Local Admin Mode (Sync Active)"
    conn_badge = "bg-emerald-500/20 text-emerald-300 border-emerald-500/30" if firebase_manager.is_connected else "bg-amber-500/20 text-amber-300 border-amber-500/30"

    total_projects = sum(len(u.get("projects", [])) for u in users)
    total_skills = sum(len(u.get("skills", [])) for u in users)

    user_rows = ""
    for u in users:
        uid = u.get("id") or u.get("uid") or "unknown"
        name = u.get("displayName") or u.get("fullName") or u.get("name") or "User"
        email = u.get("email", "—")
        role = u.get("targetRole") or u.get("role") or "Not set"
        
        projects = u.get("projects", [])
        skills = u.get("skills", [])
        education = u.get("educationItems") or u.get("education") or []
        experience = u.get("experience", [])
        certifications = u.get("certifications", [])

        analysis = analyzer.analyze(projects, skills, role)
        top_match = analysis.get("top_career_match", "General")
        score = analysis.get("readiness_score", 0)

        user_rows += f"""
        <tr class="border-b hover:bg-slate-50/80 transition">
            <td class="p-4">
                <div class="font-bold text-slate-800">{name}</div>
                <div class="text-xs text-slate-400 font-mono">{email}</div>
                <div class="text-[11px] text-slate-400">UID: {uid[:8]}...</div>
            </td>
            <td class="p-4 text-slate-700 font-medium text-xs">{role}</td>
            <td class="p-4 text-xs">
                <div class="space-y-1">
                    <span class="inline-block px-2 py-0.5 rounded bg-blue-50 text-blue-700 font-medium">{len(education)} Edu</span>
                    <span class="inline-block px-2 py-0.5 rounded bg-teal-50 text-teal-700 font-medium">{len(experience)} Exp</span>
                    <span class="inline-block px-2 py-0.5 rounded bg-amber-50 text-amber-700 font-medium">{len(certifications)} Cert</span>
                    <span class="inline-block px-2 py-0.5 rounded bg-purple-50 text-purple-700 font-medium">{len(skills)} Skills</span>
                    <span class="inline-block px-2 py-0.5 rounded bg-emerald-50 text-emerald-700 font-medium">{len(projects)} Proj</span>
                </div>
            </td>
            <td class="p-4">
                <span class="px-2.5 py-1 text-xs font-bold rounded-full bg-teal-100 text-teal-800">
                    {top_match} ({score}%)
                </span>
            </td>
            <td class="p-4 text-right">
                <a href="/admin/user/{uid}" class="inline-flex items-center px-3 py-1.5 bg-slate-900 hover:bg-teal-600 text-white text-xs font-bold rounded-lg transition shadow-sm">
                    Manage & Edit &rarr;
                </a>
            </td>
        </tr>
        """

    if not users:
        user_rows = """
        <tr>
            <td colspan="5" class="p-8 text-center text-slate-400 text-sm">
                No users loaded yet. Add a user below or connect your serviceAccountKey.json to load live Firestore accounts.
            </td>
        </tr>
        """

    html = f"""
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Sopaan Admin | User Management</title>

    <script src="https://cdn.tailwindcss.com"></script>
    <link href="https://fonts.googleapis.com/css2?family=Plus+Jakarta+Sans:wght@400;500;600;700;800&display=swap" rel="stylesheet">
    <script src="https://unpkg.com/lucide@latest"></script>

    <style>
        body {{ font-family: 'Plus Jakarta Sans', sans-serif; }}
        .sidebar {{ width: 260px; }}
        .main-content {{ margin-left: 260px; }}
        .nav-link {{ transition: all .2s ease; }}
        .nav-link:hover {{ background: #1e4146; color: #5eead4; }}
        .nav-link.active {{ background: linear-gradient(90deg,#0f766e,#115e59); color: white; }}
        .stat-card {{ transition: transform .2s, box-shadow .2s; }}
        .stat-card:hover {{ transform: translateY(-3px); box-shadow: 0 12px 30px rgba(15,23,42,.07); }}
        .modal {{ animation: appear .2s ease-out; }}
        @keyframes appear {{
            from {{ opacity: 0; transform: translateY(12px); }}
            to {{ opacity: 1; transform: translateY(0); }}
        }}
        @media(max-width:900px) {{
            .sidebar {{ width: 75px; }}
            .sidebar .nav-text, .sidebar .brand-text, .sidebar .nav-heading {{ display:none; }}
            .sidebar .nav-link {{ justify-content:center; }}
            .main-content {{ margin-left:75px; }}
        }}
        @media(max-width:600px) {{
            .sidebar {{ display:none; }}
            .main-content {{ margin-left:0; }}
        }}
    </style>
</head>

<body class="bg-[#f5f8fc] text-slate-800 min-h-screen">

<div class="flex min-h-screen">

    <!-- SIDEBAR -->
    <aside class="sidebar fixed inset-y-0 left-0 bg-[#102e35] text-white flex flex-col z-40">

        <div class="px-6 py-7 border-b border-white/10">
            <div class="flex items-center gap-3">
                <div class="w-11 h-11 rounded-xl bg-gradient-to-br from-teal-300 to-teal-600 flex items-center justify-center text-2xl font-extrabold shadow-lg">
                    S
                </div>
                <div class="brand-text">
                    <h1 class="text-xl font-extrabold tracking-tight">sopaan<span class="text-teal-400">.</span></h1>
                    <p class="text-[10px] text-teal-300 tracking-widest font-bold uppercase">Admin Console</p>
                </div>
            </div>
        </div>

        <div class="px-4 py-6 flex-1">

            <p class="nav-heading text-[10px] uppercase tracking-[2px] text-slate-500 font-bold px-3 mb-4">
                Main Menu
            </p>

            <nav class="space-y-2">

                <a href="/" class="nav-link flex items-center gap-3 px-4 py-3 rounded-xl text-slate-300 text-sm font-semibold">
                    <i data-lucide="layout-dashboard" class="w-5 h-5"></i>
                    <span class="nav-text">Dashboard</span>
                </a>

                <a href="/admin/users" class="nav-link active flex items-center gap-3 px-4 py-3 rounded-xl text-sm font-semibold">
                    <i data-lucide="users" class="w-5 h-5"></i>
                    <span class="nav-text">Users Management</span>
                </a>

                <a href="/admin/jobs" class="nav-link flex items-center gap-3 px-4 py-3 rounded-xl text-slate-300 text-sm font-semibold">
                    <i data-lucide="briefcase-business" class="w-5 h-5"></i>
                    <span class="nav-text">Jobs &amp; Internships</span>
                </a>

                <a href="/admin/applications" class="nav-link flex items-center gap-3 px-4 py-3 rounded-xl text-slate-300 text-sm font-semibold">
                    <i data-lucide="file-check" class="w-5 h-5"></i>
                    <span class="nav-text">Applications</span>
                </a>

            </nav>

            <p class="nav-heading text-[10px] uppercase tracking-[2px] text-slate-500 font-bold px-3 mt-9 mb-4">
                Management
            </p>

            <nav class="space-y-2">
                <a href="/admin/settings" class="nav-link flex items-center gap-3 px-4 py-3 rounded-xl text-slate-300 text-sm font-semibold">
                    <i data-lucide="settings" class="w-5 h-5"></i>
                    <span class="nav-text">Settings</span>
                </a>

                <a href="/docs" target="_blank" class="nav-link flex items-center gap-3 px-4 py-3 rounded-xl text-slate-300 text-sm font-semibold">
                    <i data-lucide="code-2" class="w-5 h-5"></i>
                    <span class="nav-text">API Documentation</span>
                </a>
            </nav>
        </div>

        <div class="p-4 border-t border-white/10">
            <div class="flex items-center gap-3 p-3 rounded-xl bg-white/5">
                <div class="w-10 h-10 rounded-full bg-teal-500 flex items-center justify-center font-bold text-sm">
                    SA
                </div>
                <div class="brand-text min-w-0">
                    <p class="text-xs font-bold truncate">{ADMIN_USERNAME}</p>
                    <p class="text-[10px] text-slate-400">Administrator</p>
                </div>
            </div>
            <a href="/logout" class="flex items-center gap-3 px-4 py-3 mt-3 rounded-xl text-red-300 hover:bg-red-500/10 text-sm font-semibold">
                <i data-lucide="log-out" class="w-5 h-5"></i>
                <span class="nav-text">Logout</span>
            </a>
        </div>
    </aside>

    <!-- MAIN CONTENT -->
    <main class="main-content flex-1 min-w-0">

        <!-- TOPBAR -->
        <header class="bg-white border-b border-slate-200 px-5 md:px-9 py-5 flex flex-wrap justify-between items-center gap-4 sticky top-0 z-30">

            <div>
                <p class="text-xs text-slate-400 font-semibold mb-1">ADMINISTRATION / USERS</p>
                <h2 class="text-xl font-extrabold text-slate-900">User Management</h2>
            </div>

            <div class="flex items-center gap-3">
                <div class="hidden sm:flex items-center gap-2 px-3 py-2 bg-slate-50 rounded-xl border border-slate-200">
                    <span class="w-2 h-2 rounded-full bg-teal-500"></span>
                    <span class="text-xs font-semibold text-slate-600">Firebase: {conn_status}</span>
                </div>

                <a href="/admin/jobs" class="flex items-center gap-2 bg-teal-600 hover:bg-teal-700 text-white px-4 py-2.5 rounded-xl text-xs font-bold shadow-sm transition">
                    <i data-lucide="briefcase" class="w-4 h-4"></i>
                    Manage Jobs
                </a>
            </div>
        </header>

        <div class="p-5 md:p-9 max-w-[1600px] mx-auto">

            <!-- WELCOME -->
            <section class="mb-8">
                <div class="bg-gradient-to-r from-[#103b40] via-[#115e59] to-[#0f766e] rounded-2xl p-7 md:p-9 text-white relative overflow-hidden">

                    <div class="relative z-10 max-w-2xl">
                        <span class="text-xs uppercase tracking-widest font-bold text-teal-200">
                            Sopaan Career Platform
                        </span>

                        <h1 class="text-2xl md:text-3xl font-extrabold mt-3">
                            Manage Your Community
                        </h1>

                        <p class="text-sm text-teal-100 mt-3 leading-relaxed">
                            Monitor registered users, review career profiles,
                            track skills and discover AI-powered career insights
                            from one central dashboard.
                        </p>

                        <div class="flex flex-wrap gap-3 mt-6">
                            <button onclick="openModal()" class="bg-white text-teal-800 px-5 py-3 rounded-xl text-xs font-extrabold hover:bg-teal-50 transition">
                                + Create User Profile
                            </button>

                            <a href="/docs" target="_blank" class="border border-white/30 text-white px-5 py-3 rounded-xl text-xs font-bold hover:bg-white/10 transition">
                                View API Docs &rarr;
                            </a>
                        </div>
                    </div>

                    <div class="absolute -right-10 -bottom-28 w-80 h-80 rounded-full border-[35px] border-white/5"></div>
                    <div class="absolute right-20 -top-24 w-60 h-60 rounded-full bg-teal-400/10"></div>
                </div>
            </section>

            <!-- CONNECTION STATUS -->
            <div class="flex flex-wrap items-center justify-between gap-3 mb-7 bg-white border border-slate-200 rounded-xl px-5 py-4">
                <div class="flex items-center gap-3">
                    <div class="w-10 h-10 rounded-xl bg-teal-50 flex items-center justify-center">
                        <i data-lucide="database" class="text-teal-600 w-5 h-5"></i>
                    </div>
                    <div>
                        <h3 class="text-sm font-bold text-slate-800">Firebase Database Connection</h3>
                        <p class="text-xs text-slate-400 mt-1">Project: {PROJECT_ID}</p>
                    </div>
                </div>

                <span class="px-4 py-2 rounded-full text-xs font-bold border {conn_badge}">
                    {conn_status}
                </span>
            </div>

            <!-- STATISTICS -->
            <section class="grid grid-cols-1 sm:grid-cols-2 xl:grid-cols-4 gap-5 mb-8">

                <div class="stat-card bg-white p-6 rounded-2xl border border-slate-200 shadow-sm">
                    <div class="flex justify-between items-center">
                        <div class="w-12 h-12 rounded-xl bg-teal-50 flex items-center justify-center">
                            <i data-lucide="users" class="text-teal-600 w-6 h-6"></i>
                        </div>
                        <span class="text-[10px] text-teal-700 bg-teal-50 px-3 py-1 rounded-full font-bold">USERS</span>
                    </div>
                    <p class="text-xs font-semibold text-slate-400 mt-5">Total Registered Users</p>
                    <h2 class="text-3xl font-extrabold mt-2 text-slate-900">{len(users)}</h2>
                    <p class="text-xs text-slate-400 mt-2">Firebase user profiles</p>
                </div>

                <div class="stat-card bg-white p-6 rounded-2xl border border-slate-200 shadow-sm">
                    <div class="flex justify-between items-center">
                        <div class="w-12 h-12 rounded-xl bg-indigo-50 flex items-center justify-center">
                            <i data-lucide="folder-kanban" class="text-indigo-600 w-6 h-6"></i>
                        </div>
                        <span class="text-[10px] text-indigo-700 bg-indigo-50 px-3 py-1 rounded-full font-bold">PROJECTS</span>
                    </div>
                    <p class="text-xs font-semibold text-slate-400 mt-5">Total Projects</p>
                    <h2 class="text-3xl font-extrabold mt-2 text-slate-900">{total_projects}</h2>
                    <p class="text-xs text-slate-400 mt-2">Portfolio project records</p>
                </div>

                <div class="stat-card bg-white p-6 rounded-2xl border border-slate-200 shadow-sm">
                    <div class="flex justify-between items-center">
                        <div class="w-12 h-12 rounded-xl bg-purple-50 flex items-center justify-center">
                            <i data-lucide="brain-circuit" class="text-purple-600 w-6 h-6"></i>
                        </div>
                        <span class="text-[10px] text-purple-700 bg-purple-50 px-3 py-1 rounded-full font-bold">SKILLS</span>
                    </div>
                    <p class="text-xs font-semibold text-slate-400 mt-5">Skills Tracked</p>
                    <h2 class="text-3xl font-extrabold mt-2 text-slate-900">{total_skills}</h2>
                    <p class="text-xs text-slate-400 mt-2">Career skills records</p>
                </div>

                <div class="stat-card bg-white p-6 rounded-2xl border border-slate-200 shadow-sm">
                    <div class="flex justify-between items-center">
                        <div class="w-12 h-12 rounded-xl bg-amber-50 flex items-center justify-center">
                            <i data-lucide="shield-check" class="text-amber-600 w-6 h-6"></i>
                        </div>
                        <span class="text-[10px] text-amber-700 bg-amber-50 px-3 py-1 rounded-full font-bold">SECURITY</span>
                    </div>
                    <p class="text-xs font-semibold text-slate-400 mt-5">Admin Security</p>
                    <h2 class="text-2xl font-extrabold mt-3 text-teal-700">Protected</h2>
                    <p class="text-xs text-slate-400 mt-2">Session-based access</p>
                </div>

            </section>

            <!-- USERS TABLE -->
            <section class="bg-white rounded-2xl border border-slate-200 shadow-sm overflow-hidden">

                <div class="p-6 md:p-7 border-b border-slate-100 flex flex-wrap justify-between items-center gap-4">

                    <div>
                        <h2 class="text-lg font-extrabold text-slate-900">User Profile Management</h2>
                        <p class="text-xs text-slate-400 mt-2">
                            View and manage education, experience, certifications,
                            skills and projects.
                        </p>
                    </div>

                    <button onclick="openModal()" class="flex items-center gap-2 bg-teal-600 hover:bg-teal-700 text-white px-5 py-3 rounded-xl text-xs font-bold shadow-sm transition">
                        <i data-lucide="user-plus" class="w-4 h-4"></i>
                        Create New User
                    </button>
                </div>

                <!-- SEARCH -->
                <div class="px-6 md:px-7 py-5 flex flex-wrap gap-3 justify-between items-center">

                    <div class="relative w-full sm:max-w-sm">
                        <i data-lucide="search" class="absolute left-3 top-3 text-slate-400 w-4 h-4"></i>
                        <input id="userSearch" type="text"
                            placeholder="Search by name, email or role..."
                            class="w-full border border-slate-200 rounded-xl pl-10 pr-4 py-2.5 text-xs outline-none focus:border-teal-500 focus:ring-2 focus:ring-teal-100">
                    </div>

                    <div class="text-xs text-slate-400 font-medium">
                        Showing <strong class="text-slate-700">{len(users)}</strong> registered users
                    </div>
                </div>

                <!-- TABLE -->
                <div class="overflow-x-auto">
                    <table class="w-full text-left text-collapse" id="usersTable">

                        <thead class="bg-slate-50 text-[10px] uppercase tracking-wider text-slate-400 font-bold">
                            <tr>
                                <th class="px-6 py-4">User Details</th>
                                <th class="px-6 py-4">Target Role</th>
                                <th class="px-6 py-4">Profile Breakdown</th>
                                <th class="px-6 py-4">AI Career Match</th>
                                <th class="px-6 py-4 text-right">Actions</th>
                            </tr>
                        </thead>

                        <tbody class="divide-y divide-slate-100 text-xs">
                            {user_rows}
                        </tbody>

                    </table>
                </div>

                <div id="noResults" class="hidden text-center py-12">
                    <i data-lucide="search-x" class="w-10 h-10 text-slate-300 mx-auto mb-3"></i>
                    <p class="text-sm font-bold text-slate-600">No matching users found</p>
                    <p class="text-xs text-slate-400 mt-1">Try another name, email or career role.</p>
                </div>

            </section>

            <!-- FOOTER -->
            <footer class="mt-8 flex flex-wrap justify-between gap-3 text-[11px] text-slate-400">
                <p>&copy; 2026 Sopaan Career Platform. All rights reserved.</p>
                <p>Admin Dashboard &middot; Firebase Integration</p>
            </footer>

        </div>
    </main>
</div>

<!-- CREATE USER MODAL -->
<div id="newUserModal" class="hidden fixed inset-0 bg-slate-950/60 backdrop-blur-sm z-50 flex items-center justify-center p-4">

    <div class="modal bg-white rounded-2xl max-w-xl w-full shadow-2xl overflow-hidden max-h-[90vh] overflow-y-auto">

        <div class="bg-gradient-to-r from-[#103b40] to-teal-700 p-6 text-white flex justify-between items-center">
            <div>
                <h3 class="text-lg font-extrabold">Create New User</h3>
                <p class="text-xs text-teal-100 mt-1">Add a career profile to Sopaan.</p>
            </div>

            <button onclick="closeModal()" class="w-9 h-9 rounded-lg bg-white/10 hover:bg-white/20 text-xl">
                &times;
            </button>
        </div>

        <form action="/admin/create-user" method="POST" class="p-6 space-y-5">

            <div>
                <label class="block text-xs font-bold text-slate-600 mb-2">Full Name *</label>
                <input type="text" name="name" required
                    placeholder="Enter full name"
                    class="w-full px-4 py-3 border border-slate-200 rounded-xl text-sm outline-none focus:border-teal-500 focus:ring-2 focus:ring-teal-100">
            </div>

            <div>
                <label class="block text-xs font-bold text-slate-600 mb-2">Email Address *</label>
                <input type="email" name="email" required
                    placeholder="user@gmail.com"
                    class="w-full px-4 py-3 border border-slate-200 rounded-xl text-sm outline-none focus:border-teal-500 focus:ring-2 focus:ring-teal-100">
            </div>

            <div>
                <label class="block text-xs font-bold text-slate-600 mb-2">Target Career Role</label>
                <input type="text" name="target_role"
                    placeholder="e.g. Backend Developer"
                    class="w-full px-4 py-3 border border-slate-200 rounded-xl text-sm outline-none focus:border-teal-500">
            </div>

            <div>
                <label class="block text-xs font-bold text-slate-600 mb-2">Location</label>
                <input type="text" name="location"
                    placeholder="Kathmandu, Nepal"
                    class="w-full px-4 py-3 border border-slate-200 rounded-xl text-sm outline-none focus:border-teal-500">
            </div>

            <div class="flex justify-end gap-3 pt-4 border-t border-slate-100">
                <button type="button" onclick="closeModal()"
                    class="px-5 py-3 border border-slate-200 rounded-xl text-xs font-bold text-slate-600 hover:bg-slate-50">
                    Cancel
                </button>

                <button type="submit"
                    class="px-6 py-3 bg-teal-600 hover:bg-teal-700 text-white rounded-xl text-xs font-bold shadow-sm">
                    Save User Profile
                </button>
            </div>

        </form>
    </div>
</div>

<script>
    lucide.createIcons();

    function openModal() {{
        document.getElementById('newUserModal').classList.remove('hidden');
    }}

    function closeModal() {{
        document.getElementById('newUserModal').classList.add('hidden');
    }}

    // Close modal by clicking outside
    document.getElementById('newUserModal').addEventListener('click', function(e) {{
        if (e.target === this) closeModal();
    }});

    // Search registered users
    document.getElementById('userSearch').addEventListener('input', function() {{
        const query = this.value.toLowerCase().trim();
        const rows = document.querySelectorAll('#usersTable tbody tr');
        let visible = 0;

        rows.forEach(row => {{
            const matches = row.textContent.toLowerCase().includes(query);
            row.style.display = matches ? '' : 'none';
            if (matches) visible++;
        }});

        document.getElementById('noResults').classList.toggle('hidden', visible !== 0);
        document.getElementById('usersTable').classList.toggle('hidden', visible === 0);
    }});

    // Escape key closes modal
    document.addEventListener('keydown', function(e) {{
        if (e.key === 'Escape') closeModal();
    }});
</script>

</body>
</html>
    """
    return HTMLResponse(content=html)

# --- User Profile Detail & Section Editor ---
@app.get("/admin/user/{user_id}", response_class=HTMLResponse)
async def user_detail_editor(request: Request, user_id: str):
    if not is_authenticated(request):
        return RedirectResponse(url="/login", status_code=303)

    user = firebase_manager.get_user_by_id(user_id)
    if not user:
        return HTMLResponse("<h3>User not found.</h3><a href='/'>&larr; Back to Dashboard</a>", status_code=404)

    name = user.get("displayName") or user.get("fullName") or user.get("name") or "User"
    email = user.get("email", "")
    phone = user.get("phone", "")
    location = user.get("location", "")
    target_role = user.get("targetRole") or user.get("role", "")
    bio = user.get("bio", "")

    last_cv = user.get("lastCv") if isinstance(user.get("lastCv"), dict) else {}
    education = user.get("educationItems") or user.get("education") or last_cv.get("educationItems") or []
    experience = user.get("experience") or last_cv.get("experienceItems") or []
    certifications = user.get("certifications") or last_cv.get("certificationItems") or []
    skills = user.get("skills") or last_cv.get("skills") or []
    projects = user.get("projects") or last_cv.get("projectItems") or []

    # ML Analysis
    analysis = analyzer.analyze(projects, skills, target_role)

    def render_chips(items, field_name):
        if not items:
            return "<p class='text-xs text-slate-400 italic'>No entries yet.</p>"
        html = "<div class='space-y-2'>"
        for item in items:
            html += f"""
            <div class='flex items-center justify-between bg-slate-50 border border-slate-200 px-3 py-2 rounded-xl text-xs'>
                <span class='font-medium text-slate-800'>{item}</span>
                <form action='/admin/user/{user_id}/delete-item' method='POST' class='inline'>
                    <input type='hidden' name='field' value='{field_name}'>
                    <input type='hidden' name='item' value='{item}'>
                    <button type='submit' class='text-red-500 hover:text-red-700 font-bold ml-2'>&times;</button>
                </form>
            </div>
            """
        html += "</div>"
        return html

    cv_evidence_html = ""
    for ev in analysis.get("cv_evidences", []):
        bullets = "".join([f"<li class='text-xs text-slate-700 mb-1'>&rsaquo; {b}</li>" for b in ev.get("evidence_bullets", [])])
        cv_evidence_html += f"""
        <div class='bg-slate-50 border border-slate-200 p-3 rounded-xl mb-3'>
            <h5 class='font-bold text-xs text-indigo-700'>{ev.get('title')}</h5>
            <ul class='mt-1.5 list-none pl-1'>{bullets}</ul>
        </div>
        """

    roadmap_data = user.get("careerRoadmap") if isinstance(user.get("careerRoadmap"), dict) else {}
    roadmap_steps = roadmap_data.get("steps", [])
    roadmap_html = ""
    if not roadmap_steps:
        roadmap_html = "<p class='text-xs text-slate-400 italic'>No roadmap steps yet.</p>"
    else:
        for idx, step in enumerate(roadmap_steps):
            s_title = step.get("title", "")
            s_desc = step.get("description", "")
            s_time = step.get("timeframe", "")
            roadmap_html += f"""
            <div class='flex items-start justify-between bg-slate-50 border border-slate-200 p-3 rounded-xl mb-2 text-xs'>
                <div>
                    <p class='font-bold text-slate-800'>{idx + 1}. {s_title} <span class='text-teal-600 font-semibold'>({s_time})</span></p>
                    <p class='text-slate-600 mt-1'>{s_desc}</p>
                </div>
                <form action='/admin/user/{user_id}/delete-roadmap-step' method='POST' class='ml-3'>
                    <input type='hidden' name='step_index' value='{idx}' />
                    <button type='submit' class='text-red-500 hover:text-red-700 font-bold'>Delete</button>
                </form>
            </div>
            """

    readiness_score = analysis.get("readiness_score", analysis.get("match_score", 0))
    matched_skills = ", ".join(analysis.get("matched_skills", [])) or "None"
    missing_skills = ", ".join(analysis.get("missing_skills", [])) or "None"
    recommendations = analysis.get("recommendations", [])
    recs_html = "".join([f"<li class='text-xs text-slate-700 mb-1'>&bull; {r}</li>" for r in recommendations]) or "<li class='text-xs text-slate-400 italic'>No recommendations.</li>"

    cv_data = user.get("cv") or user.get("lastCv")
    cv_url = user.get("cvUrl") or (cv_data.get("url") if isinstance(cv_data, dict) else "")
    cv_name = user.get("cvFileName") or (cv_data.get("fileName") if isinstance(cv_data, dict) else "Uploaded CV")
    if cv_url and cv_url.startswith("data:application/pdf;base64,"):
        cv_section_html = f"<a href='/admin/user/{user_id}/cv-pdf' target='_blank' class='inline-flex items-center px-3 py-1.5 bg-teal-600 text-white text-xs font-bold rounded-lg hover:bg-teal-700'>Open {cv_name}</a>"
    elif cv_url:
        cv_section_html = f"<a href='{cv_url}' target='_blank' class='inline-flex items-center px-3 py-1.5 bg-teal-600 text-white text-xs font-bold rounded-lg hover:bg-teal-700'>Open {cv_name}</a>"
    elif isinstance(cv_data, dict) and cv_data:
        cv_rows = "".join([f"<p class='text-xs text-slate-700 mb-1'><strong>{k}:</strong> {v}</p>" for k, v in cv_data.items()])
        cv_section_html = f"<div class='bg-slate-50 border border-slate-200 p-3 rounded-xl'>{cv_rows}</div>"
    else:
        cv_section_html = "<p class='text-xs text-slate-400 italic'>No CV uploaded yet.</p>"

    cv_analysis = user.get("cvAnalysis")
    if isinstance(cv_analysis, dict) and cv_analysis:
        cv_score = cv_analysis.get("readiness_score", 0)
        cv_matched = ", ".join(cv_analysis.get("matched_skills", [])) or "None"
        cv_missing = ", ".join(cv_analysis.get("missing_skills", [])) or "None"
        cv_section_html += f"<div class='mt-3 bg-slate-50 border border-slate-200 p-3 rounded-xl text-xs'><p class='font-bold text-teal-700'>CV AI Score: {cv_score}%</p><p class='mt-1'><strong>Matched:</strong> {cv_matched}</p><p class='mt-1 text-rose-600'><strong>Missing:</strong> {cv_missing}</p></div>"

    cover_letter = user.get("coverLetter")
    if isinstance(cover_letter, dict) and cover_letter.get("content"):
        cl_title = cover_letter.get("jobTitle", "")
        cl_company = cover_letter.get("company", "")
        cl_tone = cover_letter.get("tone", "Professional")
        cl_content = str(cover_letter.get("content", "")).replace("\n", "<br>")
        cover_letter_html = f"<div class='bg-slate-50 border border-slate-200 p-3 rounded-xl text-xs'><p class='font-bold text-slate-800 mb-1'>{cl_title} · {cl_company} <span class='text-teal-600'>({cl_tone})</span></p><p class='text-slate-700 leading-relaxed'>{cl_content}</p></div>"
    else:
        cover_letter_html = "<p class='text-xs text-slate-400 italic'>No cover letter generated yet.</p>"

    cover_letter_html = cover_letter_html if "cover_letter_html" in locals() else ""

    mock_interview = user.get("mockInterview")
    interview_sessions_html = ""
    if firebase_manager.db is not None:
        try:
            sess_docs = firebase_manager.db.collection("users").document(user_id).collection("interview_sessions").stream()
            for sd in sess_docs:
                sdata = sd.to_dict() or {}
                obs = sdata.get("video_observations") or sdata.get("observations") or {}
                interview_sessions_html += (
                    f"<div class='bg-slate-50 border border-slate-200 p-3 rounded-xl text-xs mb-2'>"
                    f"<p class='font-bold text-teal-700'>{sdata.get('target_role', sdata.get('targetRole', 'Interview'))} — {sdata.get('overall_score', (sdata.get('finalReport') or {}).get('overall_score', 0))}%</p>"
                    f"<p class='text-slate-600 mt-0.5'>Duration: {sdata.get('duration_seconds', sdata.get('durationSeconds', 0))}s · Face Visible: {obs.get('face_visible_pct', 0)}%</p>"
                    f"</div>"
                )
        except Exception:
            pass

    if interview_sessions_html:
        mock_interview_html = interview_sessions_html
    elif isinstance(mock_interview, dict) and mock_interview.get("evaluation"):
        mi_eval = mock_interview.get("evaluation", {})
        mi_role = mock_interview.get("targetRole", "")
        mi_score = mi_eval.get("score", 0)
        mi_feedback = mi_eval.get("feedback", "")
        mock_interview_html = f"<div class='bg-slate-50 border border-slate-200 p-3 rounded-xl text-xs'><p class='font-bold text-teal-700'>{mi_role} — Score: {mi_score}%</p><p class='text-slate-700 mt-1'>{mi_feedback}</p></div>"
    else:
        mock_interview_html = "<p class='text-xs text-slate-400 italic'>No mock interview completed yet.</p>"

    prof_summary = user.get("professionalSummary") or (
        cv_data.get("summary", "") if isinstance(cv_data, dict) else ""
    )
    prof_summary_html = (
        f"<p class='text-xs text-slate-700 leading-relaxed bg-slate-50 border border-slate-200 p-3 rounded-xl'>{prof_summary}</p>"
        if prof_summary
        else "<p class='text-xs text-slate-400 italic'>No AI summary generated yet.</p>"
    )

    applications_html = "<p class='text-xs text-slate-400 italic'>No applications submitted yet.</p>"
    if firebase_manager.db is not None:
        try:
            app_docs = firebase_manager.db.collection("freelance_applications").where("userId", "==", user_id).stream()
            app_items = [d.to_dict() or {} for d in app_docs]
            if app_items:
                applications_html = "".join([
                    f"<div class='bg-slate-50 border border-slate-200 p-3 rounded-xl mb-2 text-xs'>"
                    f"<p class='font-bold text-slate-800'>{a.get('projectTitle', a.get('title', 'Application'))}</p>"
                    f"<p class='text-slate-600 mt-0.5'>Status: <span class='font-semibold text-teal-600'>{a.get('status', 'Submitted')}</span></p>"
                    f"</div>"
                    for a in app_items
                ])
        except Exception:
            pass

    conn_status = "Connected"
    conn_badge = "bg-teal-50 text-teal-700 border-teal-200"
    users = [user]
    total_projects = len(projects)
    total_skills = len(skills)
    user_rows = f"""
    <tr class='hover:bg-slate-50 transition'>
        <td class='px-6 py-4'>
            <p class='font-bold text-slate-900'>{user.get('name', 'Unknown')}</p>
            <p class='text-[11px] text-slate-400'>{user.get('email', '')}</p>
        </td>
        <td class='px-6 py-4 font-semibold text-slate-700'>{user.get('target_role', 'N/A')}</td>
        <td class='px-6 py-4 text-slate-600'>{total_skills} skills · {total_projects} projects</td>
        <td class='px-6 py-4'><span class='px-2.5 py-1 rounded-full text-[11px] font-bold bg-teal-50 text-teal-700'>Active</span></td>
        <td class='px-6 py-4 text-right'><a href='/admin/user/{user_id}' class='text-teal-600 font-bold hover:underline'>View</a></td>
    </tr>
    """

    html = f"""<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>User Profile — {name}</title>
    <script src="https://cdn.tailwindcss.com"></script>
</head>
<body class="bg-slate-50 text-slate-900 min-h-screen">
    <div class="max-w-5xl mx-auto px-6 py-8">
        <div class="flex items-center justify-between mb-6">
            <div>
                <a href="/" class="text-sm font-semibold text-teal-600 hover:underline">&larr; Back to Dashboard</a>
                <h1 class="text-2xl font-bold mt-1">{name}</h1>
                <p class="text-sm text-slate-500">{email} · {target_role or 'No target role'}</p>
            </div>
            <a href="/admin/jobs" class="px-4 py-2 bg-slate-900 text-white text-xs font-bold rounded-xl hover:bg-teal-600 transition">Jobs &amp; Learning Plans</a>
        </div>

        <div class="grid grid-cols-1 md:grid-cols-3 gap-6">
            <div class="md:col-span-1 bg-white border border-slate-200 rounded-2xl p-5">
                <h2 class="font-bold text-sm mb-4">Profile Info</h2>
                <form action="/admin/user/{user_id}/update-info" method="POST" class="space-y-3 text-xs">
                    <div>
                        <label class="block font-semibold text-slate-600 mb-1">Full Name</label>
                        <input type="text" name="name" value="{name}" class="w-full border border-slate-200 rounded-lg px-3 py-2" />
                    </div>
                    <div>
                        <label class="block font-semibold text-slate-600 mb-1">Target Role</label>
                        <input type="text" name="target_role" value="{target_role}" class="w-full border border-slate-200 rounded-lg px-3 py-2" />
                    </div>
                    <div>
                        <label class="block font-semibold text-slate-600 mb-1">Phone</label>
                        <input type="text" name="phone" value="{phone}" class="w-full border border-slate-200 rounded-lg px-3 py-2" />
                    </div>
                    <div>
                        <label class="block font-semibold text-slate-600 mb-1">Location</label>
                        <input type="text" name="location" value="{location}" class="w-full border border-slate-200 rounded-lg px-3 py-2" />
                    </div>
                    <div>
                        <label class="block font-semibold text-slate-600 mb-1">Bio</label>
                        <textarea name="bio" rows="3" class="w-full border border-slate-200 rounded-lg px-3 py-2">{bio}</textarea>
                    </div>
                    <button type="submit" class="w-full bg-teal-600 hover:bg-teal-700 text-white font-bold py-2 rounded-lg transition">Save Profile</button>
                </form>
            </div>

            <div class="md:col-span-2 space-y-6">
                <div class="bg-white border border-slate-200 rounded-2xl p-5">
                    <h2 class="font-bold text-sm mb-3">Skills ({len(skills)})</h2>
                    {render_chips(skills, 'skills')}
                    <form action="/admin/user/{user_id}/add-item" method="POST" class="flex gap-2 mt-3">
                        <input type="hidden" name="field" value="skills" />
                        <input type="text" name="item" placeholder="Add skill..." required class="flex-1 border border-slate-200 rounded-lg px-3 py-1.5 text-xs" />
                        <button type="submit" class="bg-slate-900 text-white text-xs font-bold px-3 py-1.5 rounded-lg">Add</button>
                    </form>
                </div>

                <div class="bg-white border border-slate-200 rounded-2xl p-5">
                    <h2 class="font-bold text-sm mb-3">Projects ({len(projects)})</h2>
                    {render_chips(projects, 'projects')}
                    <form action="/admin/user/{user_id}/add-item" method="POST" class="flex gap-2 mt-3">
                        <input type="hidden" name="field" value="projects" />
                        <input type="text" name="item" placeholder="Add project..." required class="flex-1 border border-slate-200 rounded-lg px-3 py-1.5 text-xs" />
                        <button type="submit" class="bg-slate-900 text-white text-xs font-bold px-3 py-1.5 rounded-lg">Add</button>
                    </form>
                </div>

                <div class="bg-white border border-slate-200 rounded-2xl p-5">
                    <h2 class="font-bold text-sm mb-3">Education ({len(education)})</h2>
                    {render_chips(education, 'education')}
                </div>

                <div class="bg-white border border-slate-200 rounded-2xl p-5">
                    <h2 class="font-bold text-sm mb-3">Experience ({len(experience)})</h2>
                    {render_chips(experience, 'experience')}
                </div>

                <div class="bg-white border border-slate-200 rounded-2xl p-5">
                    <h2 class="font-bold text-sm mb-3">Certifications ({len(certifications)})</h2>
                    {render_chips(certifications, 'certifications')}
                </div>

                <div class="bg-white border border-slate-200 rounded-2xl p-5">
                    <h2 class="font-bold text-sm mb-3">Career Roadmap ({len(roadmap_steps)} steps)</h2>
                    {roadmap_html}
                    <form action="/admin/user/{user_id}/add-roadmap-step" method="POST" class="space-y-2 mt-3">
                        <div class="grid grid-cols-2 gap-2">
                            <input type="text" name="title" placeholder="Step title..." required class="border border-slate-200 rounded-lg px-3 py-1.5 text-xs" />
                            <input type="text" name="timeframe" placeholder="e.g. Weeks 1-2" value="Weeks 1-2" class="border border-slate-200 rounded-lg px-3 py-1.5 text-xs" />
                        </div>
                        <div class="flex gap-2">
                            <input type="text" name="description" placeholder="Step description..." required class="flex-1 border border-slate-200 rounded-lg px-3 py-1.5 text-xs" />
                            <button type="submit" class="bg-teal-600 text-white text-xs font-bold px-3 py-1.5 rounded-lg">Add Step</button>
                        </div>
                    </form>
                </div>

                <div class="bg-white border border-slate-200 rounded-2xl p-5">
                    <h2 class="font-bold text-sm mb-3">Uploaded / Saved CV</h2>
                    {cv_section_html}
                </div>

                <div class="bg-white border border-slate-200 rounded-2xl p-5">
                    <h2 class="font-bold text-sm mb-3">Applications</h2>
                    {applications_html}
                </div>

                <div class="bg-white border border-slate-200 rounded-2xl p-5">
                    <h2 class="font-bold text-sm mb-3">AI Professional Summary</h2>
                    {prof_summary_html}
                </div>

                <div class="bg-white border border-slate-200 rounded-2xl p-5">
                    <h2 class="font-bold text-sm mb-3">AI Mock Interview</h2>
                    {mock_interview_html}
                </div>

                <div class="bg-white border border-slate-200 rounded-2xl p-5">
                    <h2 class="font-bold text-sm mb-3">AI Cover Letter</h2>
                    {cover_letter_html}
                </div>

                <div class="bg-white border border-slate-200 rounded-2xl p-5">
                    <h2 class="font-bold text-sm mb-3">Full Career Analysis</h2>
                    <div class="grid grid-cols-3 gap-3 mb-3 text-xs">
                        <div class="bg-slate-50 border border-slate-200 p-3 rounded-xl">
                            <p class="text-slate-500">Readiness Score</p>
                            <p class="text-lg font-bold text-teal-600">{readiness_score}%</p>
                        </div>
                        <div class="bg-slate-50 border border-slate-200 p-3 rounded-xl">
                            <p class="text-slate-500">Matched Skills</p>
                            <p class="font-semibold text-slate-800 mt-1">{matched_skills}</p>
                        </div>
                        <div class="bg-slate-50 border border-slate-200 p-3 rounded-xl">
                            <p class="text-slate-500">Missing Skills</p>
                            <p class="font-semibold text-rose-600 mt-1">{missing_skills}</p>
                        </div>
                    </div>
                    <h3 class="font-bold text-xs text-slate-700 mb-1">Recommendations</h3>
                    <ul class="list-none pl-1 mb-3">{recs_html}</ul>
                    <h3 class="font-bold text-xs text-slate-700 mb-1">AI CV Evidence</h3>
                    {cv_evidence_html or "<p class='text-xs text-slate-400 italic'>No CV evidence generated yet.</p>"}
                </div>
            </div>
        </div>
    </div>
</body>
</html>"""
    return HTMLResponse(content=html)

# --- Admin Protected Post Actions ---
@app.post("/admin/create-user")
async def create_user(
    request: Request,
    name: str = Form(...),
    email: str = Form(...),
    target_role: str = Form(""),
    location: str = Form("")
):
    if not is_authenticated(request):
        return RedirectResponse(url="/login", status_code=303)

    new_uid = f"user_{uuid.uuid4().hex[:8]}"
    data = {
        "uid": new_uid,
        "displayName": name,
        "fullName": name,
        "email": email,
        "targetRole": target_role,
        "location": location,
        "educationItems": [],
        "experience": [],
        "certifications": [],
        "skills": [],
        "projects": []
    }
    firebase_manager.save_user_profile(new_uid, data)
    return RedirectResponse(url=f"/admin/user/{new_uid}", status_code=303)

@app.post("/admin/user/{user_id}/update-info")
async def update_user_info(
    request: Request,
    user_id: str,
    displayName: str = Form(...),
    email: str = Form(...),
    phone: str = Form(""),
    targetRole: str = Form(""),
    location: str = Form("")
):
    if not is_authenticated(request):
        return RedirectResponse(url="/login", status_code=303)

    data = {
        "displayName": displayName,
        "fullName": displayName,
        "email": email,
        "phone": phone,
        "targetRole": targetRole,
        "location": location
    }
    firebase_manager.save_user_profile(user_id, data)
    return RedirectResponse(url=f"/admin/user/{user_id}", status_code=303)

@app.post("/admin/user/{user_id}/add-item")
async def add_profile_item(
    request: Request,
    user_id: str,
    field: str = Form(...),
    entry: str = Form(...)
):
    if not is_authenticated(request):
        return RedirectResponse(url="/login", status_code=303)

    clean_entry = entry.strip()
    if clean_entry:
        user = firebase_manager.get_user_by_id(user_id) or {}
        items = user.get(field, [])
        if not isinstance(items, list):
            items = []
        if clean_entry not in items:
            items.append(clean_entry)
        firebase_manager.save_user_profile(user_id, {field: items})

    return RedirectResponse(url=f"/admin/user/{user_id}", status_code=303)

@app.post("/admin/user/{user_id}/delete-item")
async def delete_profile_item(
    request: Request,
    user_id: str,
    field: str = Form(...),
    item: str = Form(...)
):
    if not is_authenticated(request):
        return RedirectResponse(url="/login", status_code=303)

    firebase_manager.delete_user_item(user_id, field, item)
    return RedirectResponse(url=f"/admin/user/{user_id}", status_code=303)

@app.post("/admin/user/{user_id}/set-skills")
async def set_skills(
    request: Request,
    user_id: str,
    skills_csv: str = Form("")
):
    if not is_authenticated(request):
        return RedirectResponse(url="/login", status_code=303)

    skill_list = [s.strip() for s in skills_csv.split(",") if s.strip()]
    firebase_manager.save_user_profile(user_id, {"skills": skill_list})
    return RedirectResponse(url=f"/admin/user/{user_id}", status_code=303)


@app.get("/admin/jobs", response_class=HTMLResponse)
async def admin_jobs_page(request: Request):
    if not is_authenticated(request):
        return RedirectResponse(url="/login", status_code=303)

    jobs = firebase_manager.get_opportunities("job")
    internships = firebase_manager.get_opportunities("internship")
    freelance = firebase_manager.get_opportunities("freelance")
    learning_plans = firebase_manager.get_opportunities("learning_plan")

    def render_rows(items, kind):
        if not items:
            return '<tr><td colspan="5" style="text-align:center;color:#64748b;">No items yet.</td></tr>'
        rows = ""
        for item in items:
            skills_str = ", ".join(item.get("skills", []))
            rows += f"""
            <tr>
                <td><strong>{item.get("title", "")}</strong></td>
                <td>{item.get("company", item.get("client", ""))}</td>
                <td>{item.get("location", item.get("budget", ""))}</td>
                <td>{skills_str}</td>
                <td>
                    <form method="post" action="/admin/jobs/delete" style="margin:0;">
                        <input type="hidden" name="kind" value="{kind}"/>
                        <input type="hidden" name="item_id" value="{item.get("id", "")}"/>
                        <button type="submit" style="background:#ef4444;color:#fff;border:none;padding:6px 10px;border-radius:6px;cursor:pointer;">Delete</button>
                    </form>
                </td>
            </tr>"""
        return rows

    def render_learning_rows(items):
        if not items:
            return '<tr><td colspan="5" style="text-align:center;color:#64748b;">No learning plans yet.</td></tr>'
        rows = ""
        for item in items:
            pdf_link = f'<a href="{item.get("pdf_url", "")}" target="_blank">PDF</a>' if item.get("pdf_url") else "—"
            quiz_count = len(item.get("quiz_questions", []))
            rows += f"""
            <tr>
                <td><strong>{item.get("title", "")}</strong></td>
                <td>{item.get("tag", "")} ({item.get("difficulty", "")})</td>
                <td>{pdf_link}</td>
                <td>{quiz_count} Qs</td>
                <td>
                    <form method="post" action="/admin/learning/delete" style="margin:0;">
                        <input type="hidden" name="item_id" value="{item.get("id", "")}"/>
                        <button type="submit" style="background:#ef4444;color:#fff;border:none;padding:6px 10px;border-radius:6px;cursor:pointer;">Delete</button>
                    </form>
                </td>
            </tr>"""
        return rows

    template_path = os.path.join(os.path.dirname(__file__), "templates", "admin_jobs.html")
    with open(template_path, "r", encoding="utf-8") as f:
        html = f.read()
    html = (
        html.replace("__JOBS_COUNT__", str(len(jobs)))
        .replace("__JOBS_ROWS__", render_rows(jobs, "job"))
        .replace("__INTERNSHIPS_COUNT__", str(len(internships)))
        .replace("__INTERNSHIPS_ROWS__", render_rows(internships, "internship"))
        .replace("__FREELANCE_COUNT__", str(len(freelance)))
        .replace("__FREELANCE_ROWS__", render_rows(freelance, "freelance"))
        .replace("__LEARNING_PLANS_COUNT__", str(len(learning_plans)))
        .replace("__LEARNING_PLANS_ROWS__", render_learning_rows(learning_plans))
    )
    return HTMLResponse(content=html)


@app.post("/admin/jobs/add")
async def admin_jobs_add(
    request: Request,
    kind: str = Form("internship"),
    title: str = Form(...),
    company: str = Form(...),
    location: str = Form(""),
    skills_csv: str = Form(""),
    description: str = Form(""),
):
    if not is_authenticated(request):
        return RedirectResponse(url="/login", status_code=303)

    skills = [s.strip() for s in skills_csv.split(",") if s.strip()]
    firebase_manager.add_opportunity(kind, {
        "title": title.strip(),
        "company": company.strip(),
        "location": location.strip(),
        "skills": skills,
        "description": description.strip(),
        "status": "Published",
    })
    return RedirectResponse(url="/admin/jobs", status_code=303)


@app.post("/admin/jobs/delete")
async def admin_jobs_delete(
    request: Request,
    kind: str = Form("internship"),
    item_id: str = Form(...),
):
    if not is_authenticated(request):
        return RedirectResponse(url="/login", status_code=303)

    firebase_manager.delete_opportunity(kind, item_id)
    return RedirectResponse(url="/admin/jobs", status_code=303)


def _parse_quiz_text(quiz_text: str) -> List[Dict[str, Any]]:
    """Parse lines of `Question | OptA, OptB, OptC | CorrectIndex` into quiz dicts."""
    questions: List[Dict[str, Any]] = []
    for raw_line in (quiz_text or "").splitlines():
        line = raw_line.strip()
        if not line:
            continue
        parts = [p.strip() for p in line.split("|")]
        if len(parts) < 2:
            continue
        q_text = parts[0]
        options = [o.strip() for o in parts[1].split(",") if o.strip()]
        if not options:
            continue
        try:
            correct_idx = int(parts[2]) if len(parts) > 2 else 0
        except ValueError:
            correct_idx = 0
        correct_idx = max(0, min(correct_idx, len(options) - 1))
        questions.append({
            "question": q_text,
            "options": options,
            "correct_index": correct_idx,
        })
    return questions


@app.post("/admin/learning/add")
async def admin_learning_add(
    request: Request,
    title: str = Form(...),
    tag: str = Form("Technical"),
    priority: str = Form("High"),
    duration: str = Form("4 hrs"),
    difficulty: str = Form("Beginner"),
    reason: str = Form(""),
    pdf_url: str = Form(""),
    quiz_text: str = Form(""),
):
    if not is_authenticated(request):
        return RedirectResponse(url="/login", status_code=303)

    quiz_questions = _parse_quiz_text(quiz_text)
    firebase_manager.add_opportunity("learning_plan", {
        "title": title.strip(),
        "tag": tag.strip(),
        "priority": priority.strip(),
        "duration": duration.strip(),
        "difficulty": difficulty.strip(),
        "type": "PDF + Quiz" if (pdf_url.strip() and quiz_questions) else ("PDF" if pdf_url.strip() else "Quiz"),
        "reason": reason.strip(),
        "pdf_url": pdf_url.strip(),
        "quiz_questions": quiz_questions,
        "status": "Published",
    })
    return RedirectResponse(url="/admin/jobs", status_code=303)


@app.post("/admin/learning/delete")
async def admin_learning_delete(
    request: Request,
    item_id: str = Form(...),
):
    if not is_authenticated(request):
        return RedirectResponse(url="/login", status_code=303)

    firebase_manager.delete_opportunity("learning_plan", item_id)
    return RedirectResponse(url="/admin/jobs", status_code=303)


@app.get("/api/learning-plans")
async def api_learning_plans():
    plans = firebase_manager.get_opportunities("learning_plan")
    return {"status": "success", "learning_plans": plans}


@app.get("/admin/applications", response_class=HTMLResponse)
async def admin_applications_page(request: Request):
    if not is_authenticated(request):
        return RedirectResponse(url="/login", status_code=303)

    apps: List[Dict[str, Any]] = []
    if firebase_manager.db is not None:
        try:
            for col in ("freelance_applications", "job_applications"):
                for d in firebase_manager.db.collection(col).stream():
                    item = d.to_dict() or {}
                    item["id"] = d.id
                    item["_source"] = col
                    apps.append(item)
        except Exception as e:
            print(f"[Firebase] Error reading applications: {e}")

    rows_html = ""
    if not apps:
        rows_html = "<tr><td colspan='5' class='px-6 py-8 text-center text-sm text-slate-400'>No applications submitted yet.</td></tr>"
    else:
        for a in apps:
            uid = a.get("userId", "")
            title = a.get("projectTitle") or a.get("jobTitle") or a.get("title") or "Application"
            applicant = a.get("applicantName") or a.get("email") or uid or "User"
            status = a.get("status", "Submitted")
            source = "Freelance" if a.get("_source") == "freelance_applications" else "Job"
            rows_html += f"""
            <tr class='hover:bg-slate-50 transition'>
                <td class='px-6 py-4 font-semibold text-slate-900'>{title}</td>
                <td class='px-6 py-4 text-slate-700'>{applicant}</td>
                <td class='px-6 py-4'><span class='px-2.5 py-1 rounded-full text-xs font-bold bg-indigo-50 text-indigo-700'>{source}</span></td>
                <td class='px-6 py-4'><span class='px-2.5 py-1 rounded-full text-xs font-bold bg-teal-50 text-teal-700'>{status}</span></td>
                <td class='px-6 py-4 text-right'><a href='/admin/user/{uid}' class='text-teal-600 font-bold hover:underline'>View User</a></td>
            </tr>"""

    html = f"""<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Applications — Sopaan Admin</title>
    <script src="https://cdn.tailwindcss.com"></script>
</head>
<body class="bg-slate-50 text-slate-900 min-h-screen">
    <div class="max-w-6xl mx-auto px-6 py-8">
        <div class="flex items-center justify-between mb-6">
            <div>
                <a href="/" class="text-sm font-semibold text-teal-600 hover:underline">&larr; Back to Dashboard</a>
                <h1 class="text-2xl font-bold mt-1">Applications ({len(apps)})</h1>
                <p class="text-sm text-slate-500">All job and freelance applications submitted by users.</p>
            </div>
            <a href="/admin/jobs" class="px-4 py-2 bg-slate-900 text-white text-xs font-bold rounded-xl hover:bg-teal-600 transition">Jobs &amp; Learning Plans</a>
        </div>

        <div class="bg-white border border-slate-200 rounded-2xl overflow-hidden">
            <table class="w-full text-left text-sm">
                <thead class="bg-slate-50 border-b border-slate-200 text-xs uppercase text-slate-500">
                    <tr>
                        <th class="px-6 py-3">Opportunity</th>
                        <th class="px-6 py-3">Applicant</th>
                        <th class="px-6 py-3">Type</th>
                        <th class="px-6 py-3">Status</th>
                        <th class="px-6 py-3 text-right">Action</th>
                    </tr>
                </thead>
                <tbody class="divide-y divide-slate-100">
                    {rows_html}
                </tbody>
            </table>
        </div>
    </div>
</body>
</html>"""
    return HTMLResponse(content=html)


@app.get("/admin/user/{user_id}/cv-pdf")
async def admin_user_cv_pdf(request: Request, user_id: str):
    if not is_authenticated(request):
        return RedirectResponse(url="/login", status_code=303)
    user = firebase_manager.get_user_by_id(user_id) or {}
    cv_data = user.get("cv") or user.get("lastCv")
    cv_url = user.get("cvUrl") or (cv_data.get("url") if isinstance(cv_data, dict) else "")
    if not cv_url:
        raise HTTPException(status_code=404, detail="No CV found")
    if cv_url.startswith("data:application/pdf;base64,"):
        import base64
        from fastapi.responses import Response
        raw = base64.b64decode(cv_url.split(",", 1)[1])
        return Response(content=raw, media_type="application/pdf")
    return RedirectResponse(url=cv_url, status_code=302)


@app.post("/api/upload-cv")
async def api_upload_cv(payload: Dict[str, Any]):
    user_id = str(payload.get("user_id") or "").strip()
    if not user_id:
        raise HTTPException(status_code=400, detail="user_id is required")

    cv_data = payload.get("cv") if isinstance(payload.get("cv"), dict) else {}
    cv_url = str(payload.get("cv_url") or cv_data.get("url") or "").strip()
    cv_name = str(payload.get("file_name") or cv_data.get("fileName") or "CV").strip()
    skills = [str(s).strip() for s in (payload.get("skills") or cv_data.get("skills") or []) if str(s).strip()]
    projects = [str(p).strip() for p in (payload.get("projects") or cv_data.get("projects") or []) if str(p).strip()]
    target_role = str(payload.get("target_role") or cv_data.get("targetRole") or "").strip()

    update_payload: Dict[str, Any] = {
        "cv": cv_data or {"fileName": cv_name, "url": cv_url},
        "cvFileName": cv_name,
    }
    if cv_url:
        update_payload["cvUrl"] = cv_url
    if skills:
        update_payload["skills"] = skills
    if projects:
        update_payload["projects"] = projects
    if target_role:
        update_payload["targetRole"] = target_role

    firebase_manager.save_user_profile(user_id, update_payload)
    from ml.cv_upload_ml import analyze_uploaded_cv
    analysis = analyze_uploaded_cv(update_payload["cv"], skills, projects, target_role)
    firebase_manager.save_user_profile(user_id, {"cvAnalysis": analysis})
    return {"status": "success", "cv": update_payload["cv"], "analysis": analysis}


@app.post("/api/generate-cover-letter")
async def api_generate_cover_letter(payload: Dict[str, Any]):
    user_id = str(payload.get("user_id") or "").strip()
    if not user_id:
        raise HTTPException(status_code=400, detail="user_id is required")

    from ml.cover_letter_ml import generate_cover_letter

    full_name = str(payload.get("full_name") or "Candidate")
    job_title = str(payload.get("job_title") or "")
    company = str(payload.get("company") or "")
    tone = str(payload.get("tone") or "Professional")
    skills = [str(s).strip() for s in (payload.get("skills") or []) if str(s).strip()]
    projects = [str(p).strip() for p in (payload.get("projects") or []) if str(p).strip()]

    letter = generate_cover_letter(
        full_name=full_name,
        job_title=job_title,
        company=company,
        skills=skills,
        projects=projects,
        tone=tone,
    )
    firebase_manager.save_user_profile(user_id, {
        "coverLetter": {
            "jobTitle": job_title,
            "company": company,
            "tone": tone,
            "content": letter,
        }
    })
    return {"status": "success", "cover_letter": letter}


@app.post("/api/mock-interview/questions")
async def api_mock_interview_questions(payload: Dict[str, Any]):
    from ml.mock_interview_ml import generate_interview_questions

    target_role = str(payload.get("target_role") or "Software Developer")
    skills = [str(s).strip() for s in (payload.get("skills") or []) if str(s).strip()]
    questions = generate_interview_questions(target_role, skills)
    return {"status": "success", "questions": questions}


@app.post("/api/mock-interview/evaluate")
async def api_mock_interview_evaluate(payload: Dict[str, Any]):
    user_id = str(payload.get("user_id") or "").strip()
    if not user_id:
        raise HTTPException(status_code=400, detail="user_id is required")

    from ml.mock_interview_ml import evaluate_interview_answers

    target_role = str(payload.get("target_role") or "Software Developer")
    qa_list = payload.get("qa_list") if isinstance(payload.get("qa_list"), list) else []
    result = evaluate_interview_answers(target_role, qa_list)

    firebase_manager.save_user_profile(user_id, {
        "mockInterview": {
            "targetRole": target_role,
            "qaList": qa_list,
            "evaluation": result,
        }
    })
    return {"status": "success", "evaluation": result}


@app.post("/api/generate-summary")
async def api_generate_summary(payload: Dict[str, Any]):
    user_id = str(payload.get("user_id") or "").strip()
    if not user_id:
        raise HTTPException(status_code=400, detail="user_id is required")

    from ml.summary_ml import generate_professional_summary

    full_name = str(payload.get("full_name") or "Candidate")
    target_role = str(payload.get("target_role") or "Software Developer")
    skills = [str(s).strip() for s in (payload.get("skills") or []) if str(s).strip()]
    projects = [str(p).strip() for p in (payload.get("projects") or []) if str(p).strip()]
    experience = [str(e).strip() for e in (payload.get("experience") or []) if str(e).strip()]

    summary = generate_professional_summary(
        full_name=full_name,
        target_role=target_role,
        skills=skills,
        projects=projects,
        experience=experience,
    )
    firebase_manager.save_user_profile(user_id, {
        "professionalSummary": summary,
    })
    return {"status": "success", "summary": summary}

@app.post("/api/match-jobs")
async def match_jobs(payload: Dict[str, Any]):
    kind = str(payload.get("kind") or "internship")
    skills = [str(s) for s in (payload.get("skills") or []) if str(s).strip()]
    target_role = str(payload.get("target_role") or "")
    opportunities = firebase_manager.get_opportunities(kind)
    matched = compute_job_matches(skills, opportunities, target_role)
    return {"status": "success", "kind": kind, "matches": matched}


# ---------------------------------------------------------------------------
# Live Video Interview + OpenCV Motion Detection Endpoints
# ---------------------------------------------------------------------------

@app.post("/api/interview/start")
async def api_interview_start(payload: Dict[str, Any]):
    from ml.live_interview_ml import start_interview_session

    user_id = str(payload.get("user_id") or "guest")
    target_role = str(payload.get("target_role") or "Software Developer")
    category = str(payload.get("category") or "All")
    skills = [str(s).strip() for s in (payload.get("skills") or []) if str(s).strip()]
    result = start_interview_session(user_id, target_role, category, skills)
    return {"status": "success", **result}


@app.post("/api/interview/analyze-frame")
async def api_interview_analyze_frame(payload: Dict[str, Any]):
    from ml.live_interview_ml import analyze_video_frame

    session_id = str(payload.get("session_id") or "")
    image_b64 = str(payload.get("image_base64") or "")
    obs = analyze_video_frame(session_id, image_b64)
    return {"status": "success", **obs}


@app.post("/api/interview/voice-transcription")
async def api_interview_voice_transcription(payload: Dict[str, Any]):
    transcript = str(payload.get("transcript") or "").strip()
    return {"status": "success", "transcript": transcript}


@app.post("/api/interview/answer-analysis")
async def api_interview_answer_analysis(payload: Dict[str, Any]):
    from ml.live_interview_ml import evaluate_answer_ai

    session_id = str(payload.get("session_id") or "")
    question = payload.get("question") if isinstance(payload.get("question"), dict) else {}
    answer_text = str(payload.get("answer_text") or "")
    analysis = evaluate_answer_ai(session_id, question, answer_text)
    return {"status": "success", "analysis": analysis}


@app.post("/api/interview/next-question")
async def api_interview_next_question(payload: Dict[str, Any]):
    from ml.live_interview_ml import generate_dynamic_question, get_session

    session_id = str(payload.get("session_id") or "")
    session = get_session(session_id)
    target_role = str(payload.get("target_role") or (session["target_role"] if session else "Software Developer"))
    category = str(payload.get("category") or (session["category"] if session else "All"))
    difficulty = str(payload.get("difficulty") or (session["difficulty"] if session else "medium"))
    asked = [str(q) for q in (payload.get("asked_questions") or [])]
    last_answer = str(payload.get("last_answer") or "")
    last_score = payload.get("last_score")
    skills = [str(s) for s in (payload.get("skills") or (session["skills"] if session else []))]

    q = generate_dynamic_question(
        target_role=target_role,
        category=category,
        difficulty=difficulty,
        asked_questions=asked,
        last_answer=last_answer,
        last_score=int(last_score) if last_score is not None else None,
        skills=skills,
    )
    if session is not None:
        session["questions"].append(q)
        session["difficulty"] = q.get("difficulty", difficulty)
    return {"status": "success", "question": q}


@app.post("/api/interview/end")
async def api_interview_end(payload: Dict[str, Any]):
    from ml.live_interview_ml import finalize_interview_session, get_session

    session_id = str(payload.get("session_id") or "")
    report = finalize_interview_session(session_id)
    session = get_session(session_id)
    user_id = str(payload.get("user_id") or (session["user_id"] if session else ""))

    if user_id and firebase_manager.db is not None and "error" not in report:
        try:
            from firebase_admin import firestore as fb_firestore
            firebase_manager.db.collection("users").document(user_id).collection("interview_sessions").document(session_id).set({
                **report,
                "createdAt": fb_firestore.SERVER_TIMESTAMP,
            })
            firebase_manager.save_user_profile(user_id, {
                "mockInterview": {
                    "targetRole": report.get("target_role", ""),
                    "evaluation": {
                        "score": report.get("overall_score", 0),
                        "feedback": f"Live Video Interview ({report.get('category', 'All')}) — {report.get('overall_score', 0)}%",
                    },
                }
            })
        except Exception as e:
            print(f"[Firebase] Error saving interview session: {e}")

    return {"status": "success", "report": report}


@app.get("/api/interview/report/{session_id}")
async def api_interview_report(session_id: str):
    from ml.live_interview_ml import get_session

    session = get_session(session_id)
    if not session or not session.get("report"):
        raise HTTPException(status_code=404, detail="Interview report not found")
    return {"status": "success", "report": session["report"]}


# ---------------------------------------------------------------------------
# Admin Panel: Manage & Edit Interview Questions (Firebase: interview_questions)
# ---------------------------------------------------------------------------

@app.get("/api/interview-questions")
async def api_interview_questions():
    questions = firebase_manager.get_opportunities("interview_questions")
    return {"status": "success", "questions": questions}


@app.get("/admin/interview-questions", response_class=HTMLResponse)
async def admin_interview_questions_page(request: Request):
    if not is_authenticated(request):
        return RedirectResponse(url="/login", status_code=303)

    questions = firebase_manager.get_opportunities("interview_questions")
    rows_html = ""
    if not questions:
        rows_html = "<tr><td colspan='4' class='px-6 py-8 text-center text-sm text-slate-400'>No custom interview questions yet. Add one above.</td></tr>"
    else:
        for q in questions:
            qid = q.get("id", "")
            q_text = str(q.get("question_text", "")).replace("'", "&#39;")
            q_cat = q.get("category", "Technical")
            q_role = q.get("target_role", "General")
            q_keys = ", ".join(q.get("expected_key_points", []))
            rows_html += f"""
            <tr class='border-t border-slate-100'>
                <td class='px-4 py-3 text-sm text-slate-900 font-medium'>{q_text}</td>
                <td class='px-4 py-3 text-xs text-slate-600'>{q_cat}</td>
                <td class='px-4 py-3 text-xs text-slate-600'>{q_role}</td>
                <td class='px-4 py-3 text-right'>
                    <details class='inline-block text-left mr-2'>
                        <summary class='cursor-pointer text-xs font-bold text-teal-600 hover:underline'>Edit</summary>
                        <form method='post' action='/admin/interview-questions/update' class='mt-2 p-3 bg-slate-50 border border-slate-200 rounded-xl space-y-2 w-72'>
                            <input type='hidden' name='item_id' value='{qid}' />
                            <textarea name='question_text' rows='2' required class='w-full border border-slate-200 rounded-lg px-2 py-1 text-xs'>{q_text}</textarea>
                            <input type='text' name='category' value='{q_cat}' class='w-full border border-slate-200 rounded-lg px-2 py-1 text-xs' />
                            <input type='text' name='target_role' value='{q_role}' class='w-full border border-slate-200 rounded-lg px-2 py-1 text-xs' />
                            <input type='text' name='key_points_csv' value='{q_keys}' placeholder='Key points (comma-separated)' class='w-full border border-slate-200 rounded-lg px-2 py-1 text-xs' />
                            <button type='submit' class='bg-teal-600 text-white text-xs font-bold px-3 py-1 rounded-lg'>Save Changes</button>
                        </form>
                    </details>
                    <form method='post' action='/admin/interview-questions/delete' class='inline'>
                        <input type='hidden' name='item_id' value='{qid}' />
                        <button type='submit' class='text-xs font-bold text-red-500 hover:text-red-700'>Delete</button>
                    </form>
                </td>
            </tr>"""

    html = f"""<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Interview Questions — Sopaan Admin</title>
    <script src="https://cdn.tailwindcss.com"></script>
</head>
<body class="bg-slate-50 text-slate-900 min-h-screen">
    <div class="max-w-5xl mx-auto px-6 py-8">
        <div class="flex items-center justify-between mb-6">
            <div>
                <a href="/" class="text-sm font-semibold text-teal-600 hover:underline">&larr; Back to Dashboard</a>
                <h1 class="text-2xl font-bold mt-1">Interview Questions ({len(questions)})</h1>
                <p class="text-sm text-slate-500">Add, edit, or delete mock interview questions synced with Firebase.</p>
            </div>
            <a href="/admin/jobs" class="px-4 py-2 bg-slate-900 text-white text-xs font-bold rounded-xl hover:bg-teal-600 transition">Jobs &amp; Learning Plans</a>
        </div>

        <div class="bg-white border border-slate-200 rounded-2xl p-5 mb-6">
            <h2 class="font-bold text-sm mb-3">Add Interview Question</h2>
            <form method="post" action="/admin/interview-questions/add" class="space-y-3 text-xs">
                <textarea name="question_text" rows="2" placeholder="Enter interview question..." required class="w-full border border-slate-200 rounded-lg px-3 py-2"></textarea>
                <div class="grid grid-cols-3 gap-3">
                    <select name="category" class="border border-slate-200 rounded-lg px-3 py-2">
                        <option value="Technical">Technical</option>
                        <option value="Behavioral">Behavioral</option>
                        <option value="System Design">System Design</option>
                        <option value="HR">HR</option>
                    </select>
                    <input type="text" name="target_role" placeholder="Target Role (e.g. Flutter Developer)" class="border border-slate-200 rounded-lg px-3 py-2" />
                    <input type="text" name="key_points_csv" placeholder="Key points (comma-separated)" class="border border-slate-200 rounded-lg px-3 py-2" />
                </div>
                <button type="submit" class="bg-teal-600 hover:bg-teal-700 text-white font-bold px-4 py-2 rounded-lg">Add Question</button>
            </form>
        </div>

        <div class="bg-white border border-slate-200 rounded-2xl overflow-hidden">
            <table class="w-full text-left">
                <thead class="bg-slate-50 border-b border-slate-200 text-xs uppercase text-slate-500">
                    <tr>
                        <th class="px-4 py-3">Question</th>
                        <th class="px-4 py-3">Category</th>
                        <th class="px-4 py-3">Target Role</th>
                        <th class="px-4 py-3 text-right">Actions</th>
                    </tr>
                </thead>
                <tbody>{rows_html}</tbody>
            </table>
        </div>
    </div>
</body>
</html>"""
    return HTMLResponse(content=html)


@app.post("/admin/interview-questions/add")
async def admin_interview_questions_add(
    request: Request,
    question_text: str = Form(...),
    category: str = Form("Technical"),
    target_role: str = Form("General"),
    key_points_csv: str = Form(""),
):
    if not is_authenticated(request):
        return RedirectResponse(url="/login", status_code=303)
    keys = [k.strip() for k in key_points_csv.split(",") if k.strip()]
    firebase_manager.add_opportunity("interview_questions", {
        "question_text": question_text.strip(),
        "category": category.strip(),
        "target_role": target_role.strip() or "General",
        "expected_key_points": keys,
    })
    return RedirectResponse(url="/admin/interview-questions", status_code=303)


@app.post("/admin/interview-questions/update")
async def admin_interview_questions_update(
    request: Request,
    item_id: str = Form(...),
    question_text: str = Form(...),
    category: str = Form("Technical"),
    target_role: str = Form("General"),
    key_points_csv: str = Form(""),
):
    if not is_authenticated(request):
        return RedirectResponse(url="/login", status_code=303)
    keys = [k.strip() for k in key_points_csv.split(",") if k.strip()]
    firebase_manager.add_opportunity("interview_questions", {
        "id": item_id.strip(),
        "question_text": question_text.strip(),
        "category": category.strip(),
        "target_role": target_role.strip() or "General",
        "expected_key_points": keys,
    })
    return RedirectResponse(url="/admin/interview-questions", status_code=303)


@app.post("/admin/interview-questions/delete")
async def admin_interview_questions_delete(
    request: Request,
    item_id: str = Form(...),
):
    if not is_authenticated(request):
        return RedirectResponse(url="/login", status_code=303)
    firebase_manager.delete_opportunity("interview_questions", item_id)
    return RedirectResponse(url="/admin/interview-questions", status_code=303)

if __name__ == "__main__":
    import uvicorn
    uvicorn.run("main:app", host="0.0.0.0", port=8000, reload=True)
