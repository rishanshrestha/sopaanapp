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
        <title>Sopaan Admin Panel — Firebase Users & Career Sections</title>
        <script src="https://cdn.tailwindcss.com"></script>
        <link href="https://fonts.googleapis.com/css2?family=Plus+Jakarta+Sans:wght@400;500;600;700;800&display=swap" rel="stylesheet">
        <style>body {{ font-family: 'Plus Jakarta Sans', sans-serif; }}</style>
    </head>
    <body class="bg-slate-100 min-h-screen text-slate-800">
        <!-- Topbar -->
        <header class="bg-slate-900 text-white shadow-lg sticky top-0 z-50">
            <div class="max-w-7xl mx-auto px-6 py-4 flex justify-between items-center">
                <div class="flex items-center space-x-3">
                    <div class="w-10 h-10 rounded-xl bg-gradient-to-tr from-teal-400 to-indigo-500 flex items-center justify-center font-extrabold text-xl text-white shadow-md">S</div>
                    <div>
                        <h1 class="text-xl font-bold tracking-tight">Sopaan Admin Panel</h1>
                        <p class="text-xs text-teal-400 font-medium">Logged in as: <strong class="text-white">{ADMIN_USERNAME}</strong></p>
                    </div>
                </div>
                <div class="flex items-center space-x-3">
                    <span class="px-3 py-1 text-xs font-semibold rounded-full border {conn_badge}">{conn_status}</span>
                    <a href="/admin/jobs" class="px-3 py-1.5 bg-teal-600 hover:bg-teal-700 text-white text-xs font-bold rounded-lg transition shadow">Jobs &amp; Internships</a>
                    <a href="/docs" target="_blank" class="px-3 py-1.5 bg-slate-800 hover:bg-slate-700 text-slate-200 text-xs font-bold rounded-lg transition border border-slate-700">API Docs</a>
                    <a href="/logout" class="px-3.5 py-1.5 bg-red-600 hover:bg-red-700 text-white text-xs font-bold rounded-lg transition shadow">Logout</a>
                </div>
            </div>
        </header>

        <main class="max-w-7xl mx-auto px-6 py-8">
            <!-- Setup Guide Alert -->
            <div class="bg-amber-50 border border-amber-200 rounded-2xl p-5 mb-8 flex flex-col md:flex-row justify-between items-start md:items-center gap-4">
                <div class="space-y-1">
                    <div class="flex items-center space-x-2">
                        <span class="w-2.5 h-2.5 rounded-full bg-amber-500"></span>
                        <h3 class="text-sm font-bold text-amber-900">How to load your live Firebase Users into this Admin Panel:</h3>
                    </div>
                    <p class="text-xs text-amber-800">
                        Firestore database is protected by Firebase Security Rules. To fetch all mobile users directly, download your service key from 
                        <strong>Firebase Console &rarr; Project Settings &rarr; Service Accounts &rarr; Generate new private key</strong> and save it as:
                    </p>
                    <code class="text-xs bg-amber-100 text-amber-900 font-mono px-2 py-0.5 rounded">d:\sopaan_app\ml_backend\serviceAccountKey.json</code>
                </div>
                <button onclick="document.getElementById('newUserModal').classList.remove('hidden')" class="px-4 py-2 bg-amber-700 hover:bg-amber-800 text-white text-xs font-bold rounded-xl whitespace-nowrap shadow-sm">
                    + Add or Import User
                </button>
            </div>
            <div class="grid grid-cols-1 md:grid-cols-4 gap-6 mb-8">
                <div class="bg-white p-6 rounded-2xl border border-slate-200/80 shadow-sm">
                    <p class="text-xs font-bold uppercase tracking-wider text-slate-400">Total Users</p>
                    <p class="text-3xl font-extrabold text-slate-900 mt-2">{len(users)}</p>
                    <p class="text-xs text-teal-600 font-medium mt-1">Firebase Project: {PROJECT_ID}</p>
                </div>
                <div class="bg-white p-6 rounded-2xl border border-slate-200/80 shadow-sm">
                    <p class="text-xs font-bold uppercase tracking-wider text-slate-400">Total Projects</p>
                    <p class="text-3xl font-extrabold text-indigo-600 mt-2">{total_projects}</p>
                    <p class="text-xs text-indigo-500 font-medium mt-1">Ready for STAR CV conversion</p>
                </div>
                <div class="bg-white p-6 rounded-2xl border border-slate-200/80 shadow-sm">
                    <p class="text-xs font-bold uppercase tracking-wider text-slate-400">Skills Tracked</p>
                    <p class="text-3xl font-extrabold text-purple-600 mt-2">{total_skills}</p>
                    <p class="text-xs text-purple-500 font-medium mt-1">Mapped to tech careers</p>
                </div>
                <div class="bg-white p-6 rounded-2xl border border-slate-200/80 shadow-sm">
                    <p class="text-xs font-bold uppercase tracking-wider text-slate-400">Admin Security</p>
                    <p class="text-3xl font-extrabold text-teal-600 mt-2">Protected</p>
                    <p class="text-xs text-slate-400 font-medium mt-1">Session Cookie Active</p>
                </div>
            </div>

            <!-- Users Table -->
            <div class="bg-white rounded-2xl border border-slate-200/80 shadow-sm overflow-hidden mb-8">
                <div class="p-6 border-b border-slate-100 flex justify-between items-center">
                    <div>
                        <h2 class="text-lg font-bold text-slate-900">User Profile Management</h2>
                        <p class="text-xs text-slate-500">Live profiles with Education, Experience, Certifications, Skills & Projects</p>
                    </div>
                    <button onclick="document.getElementById('newUserModal').classList.remove('hidden')" class="px-4 py-2 bg-teal-600 hover:bg-teal-700 text-white text-xs font-bold rounded-xl transition shadow">
                        + Create New User Profile
                    </button>
                </div>
                <div class="overflow-x-auto">
                    <table class="w-full text-left text-sm">
                        <thead class="bg-slate-50 text-[11px] font-bold uppercase text-slate-400 border-b">
                            <tr>
                                <th class="p-4">User Details</th>
                                <th class="p-4">Target Role</th>
                                <th class="p-4">Profile Breakdown</th>
                                <th class="p-4">Top AI Career Match</th>
                                <th class="p-4 text-right">Actions</th>
                            </tr>
                        </thead>
                        <tbody>
                            {user_rows}
                        </tbody>
                    </table>
                </div>
            </div>

            <!-- Create New User Modal -->
            <div id="newUserModal" class="hidden fixed inset-0 bg-slate-900/50 backdrop-blur-sm z-50 flex items-center justify-center p-4">
                <div class="bg-white rounded-2xl max-w-lg w-full p-6 shadow-2xl border border-slate-200">
                    <div class="flex justify-between items-center mb-4">
                        <h3 class="text-base font-bold text-slate-900">Create / Seed New User Profile</h3>
                        <button onclick="document.getElementById('newUserModal').classList.add('hidden')" class="text-slate-400 hover:text-slate-600">&times;</button>
                    </div>
                    <form action="/admin/create-user" method="POST" class="space-y-4 text-xs font-medium">
                        <div>
                            <label class="block text-slate-600 mb-1">Full Name</label>
                            <input type="text" name="name" required placeholder="e.g. Risan Shrestha" class="w-full px-3 py-2 border rounded-lg outline-none focus:ring-2 focus:ring-teal-500">
                        </div>
                        <div>
                            <label class="block text-slate-600 mb-1">Email</label>
                            <input type="email" name="email" required placeholder="user@gmail.com" class="w-full px-3 py-2 border rounded-lg outline-none focus:ring-2 focus:ring-teal-500">
                        </div>
                        <div>
                            <label class="block text-slate-600 mb-1">Target Career Role</label>
                            <input type="text" name="target_role" placeholder="e.g. Backend Developer" class="w-full px-3 py-2 border rounded-lg outline-none focus:ring-2 focus:ring-teal-500">
                        </div>
                        <div>
                            <label class="block text-slate-600 mb-1">Location</label>
                            <input type="text" name="location" placeholder="Kathmandu, Nepal" class="w-full px-3 py-2 border rounded-lg outline-none focus:ring-2 focus:ring-teal-500">
                        </div>
                        <div class="flex justify-end space-x-3 pt-3">
                            <button type="button" onclick="document.getElementById('newUserModal').classList.add('hidden')" class="px-4 py-2 border rounded-lg text-slate-600">Cancel</button>
                            <button type="submit" class="px-4 py-2 bg-teal-600 text-white font-bold rounded-lg shadow">Save User</button>
                        </div>
                    </form>
                </div>
            </div>
        </main>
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

    education = user.get("educationItems") or user.get("education") or []
    experience = user.get("experience", [])
    certifications = user.get("certifications", [])
    skills = user.get("skills", [])
    projects = user.get("projects", [])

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

    html = f"""
    <!DOCTYPE html>
    <html lang="en">
    <head>
        <meta charset="UTF-8">
        <meta name="viewport" content="width=device-width, initial-scale=1.0">
        <title>{name} — Profile Sections & CV Evidence</title>
        <script src="https://cdn.tailwindcss.com"></script>
        <link href="https://fonts.googleapis.com/css2?family=Plus+Jakarta+Sans:wght@400;500;600;700;800&display=swap" rel="stylesheet">
        <style>body {{ font-family: 'Plus Jakarta Sans', sans-serif; }}</style>
    </head>
    <body class="bg-slate-100 min-h-screen text-slate-800">
        <header class="bg-slate-900 text-white shadow-lg sticky top-0 z-50">
            <div class="max-w-7xl mx-auto px-6 py-4 flex justify-between items-center">
                <a href="/" class="flex items-center space-x-2 text-teal-400 hover:text-teal-300 font-bold text-sm">
                    <span>&larr;</span> <span>Back to Dashboard</span>
                </a>
                <div class="flex items-center space-x-3">
                    <span class="text-xs text-slate-400">Managing UID: {user_id}</span>
                    <a href="/logout" class="px-3 py-1 bg-red-600 hover:bg-red-700 text-white text-xs font-bold rounded-lg transition">Logout</a>
                </div>
            </div>
        </header>

        <main class="max-w-7xl mx-auto px-6 py-8">
            <!-- Header Card -->
            <div class="bg-white rounded-2xl border border-slate-200/80 p-6 shadow-sm mb-8 flex flex-col md:flex-row justify-between items-start md:items-center gap-4">
                <div>
                    <h1 class="text-2xl font-extrabold text-slate-900">{name}</h1>
                    <p class="text-xs text-slate-500 font-medium">{email} &bull; {location or 'Location Not Set'}</p>
                    <p class="text-xs font-semibold text-teal-700 mt-1">Target Role: {target_role or 'Career Explorer'}</p>
                </div>
                <div class="bg-slate-50 border border-slate-200 p-4 rounded-xl text-right">
                    <p class="text-[11px] font-bold text-slate-400 uppercase">AI Recommended Match</p>
                    <p class="text-lg font-extrabold text-teal-700">{analysis.get('top_career_match')}</p>
                    <p class="text-xs font-bold text-indigo-600">Readiness Score: {analysis.get('readiness_score')}%</p>
                </div>
            </div>

            <!-- Grid Layout -->
            <div class="grid grid-cols-1 lg:grid-cols-3 gap-8">
                <!-- Left 2 Cols: Profile Sections -->
                <div class="lg:col-span-2 space-y-6">
                    <!-- Personal Info Form -->
                    <div class="bg-white p-6 rounded-2xl border border-slate-200 shadow-sm">
                        <h3 class="text-sm font-bold text-slate-900 uppercase tracking-wider mb-4">Edit Personal Information</h3>
                        <form action="/admin/user/{user_id}/update-info" method="POST" class="grid grid-cols-1 md:grid-cols-2 gap-4 text-xs font-medium">
                            <div>
                                <label class="block text-slate-600 mb-1">Full Name</label>
                                <input type="text" name="displayName" value="{name}" class="w-full px-3 py-2 border rounded-lg focus:ring-2 focus:ring-teal-500 outline-none">
                            </div>
                            <div>
                                <label class="block text-slate-600 mb-1">Email</label>
                                <input type="email" name="email" value="{email}" class="w-full px-3 py-2 border rounded-lg focus:ring-2 focus:ring-teal-500 outline-none">
                            </div>
                            <div>
                                <label class="block text-slate-600 mb-1">Phone</label>
                                <input type="text" name="phone" value="{phone}" class="w-full px-3 py-2 border rounded-lg focus:ring-2 focus:ring-teal-500 outline-none">
                            </div>
                            <div>
                                <label class="block text-slate-600 mb-1">Target Role</label>
                                <input type="text" name="targetRole" value="{target_role}" class="w-full px-3 py-2 border rounded-lg focus:ring-2 focus:ring-teal-500 outline-none">
                            </div>
                            <div class="md:col-span-2">
                                <label class="block text-slate-600 mb-1">Location</label>
                                <input type="text" name="location" value="{location}" class="w-full px-3 py-2 border rounded-lg focus:ring-2 focus:ring-teal-500 outline-none">
                            </div>
                            <div class="md:col-span-2 flex justify-end">
                                <button type="submit" class="px-4 py-2 bg-teal-600 hover:bg-teal-700 text-white font-bold rounded-lg shadow">Save Personal Info</button>
                            </div>
                        </form>
                    </div>

                    <!-- 1. Education Section -->
                    <div class="bg-white p-6 rounded-2xl border border-slate-200 shadow-sm">
                        <div class="flex justify-between items-center mb-3">
                            <h4 class="text-sm font-bold text-slate-900 uppercase tracking-wider">Education Details ({len(education)})</h4>
                        </div>
                        {render_chips(education, 'educationItems')}
                        <form action="/admin/user/{user_id}/add-item" method="POST" class="mt-3 flex gap-2">
                            <input type="hidden" name="field" value="educationItems">
                            <input type="text" name="entry" required placeholder="Degree — Institution (Year) · GPA" class="flex-1 px-3 py-2 text-xs border rounded-lg outline-none focus:ring-2 focus:ring-teal-500">
                            <button type="submit" class="px-4 py-2 bg-slate-900 hover:bg-teal-600 text-white text-xs font-bold rounded-lg">+ Add</button>
                        </form>
                    </div>

                    <!-- 2. Experience Section -->
                    <div class="bg-white p-6 rounded-2xl border border-slate-200 shadow-sm">
                        <div class="flex justify-between items-center mb-3">
                            <h4 class="text-sm font-bold text-slate-900 uppercase tracking-wider">Experience ({len(experience)})</h4>
                        </div>
                        {render_chips(experience, 'experience')}
                        <form action="/admin/user/{user_id}/add-item" method="POST" class="mt-3 flex gap-2">
                            <input type="hidden" name="field" value="experience">
                            <input type="text" name="entry" required placeholder="Role at Company (Duration)" class="flex-1 px-3 py-2 text-xs border rounded-lg outline-none focus:ring-2 focus:ring-teal-500">
                            <button type="submit" class="px-4 py-2 bg-slate-900 hover:bg-teal-600 text-white text-xs font-bold rounded-lg">+ Add</button>
                        </form>
                    </div>

                    <!-- 3. Certifications Section -->
                    <div class="bg-white p-6 rounded-2xl border border-slate-200 shadow-sm">
                        <div class="flex justify-between items-center mb-3">
                            <h4 class="text-sm font-bold text-slate-900 uppercase tracking-wider">Certifications ({len(certifications)})</h4>
                        </div>
                        {render_chips(certifications, 'certifications')}
                        <form action="/admin/user/{user_id}/add-item" method="POST" class="mt-3 flex gap-2">
                            <input type="hidden" name="field" value="certifications">
                            <input type="text" name="entry" required placeholder="Certificate Title — Issuing Organization" class="flex-1 px-3 py-2 text-xs border rounded-lg outline-none focus:ring-2 focus:ring-teal-500">
                            <button type="submit" class="px-4 py-2 bg-slate-900 hover:bg-teal-600 text-white text-xs font-bold rounded-lg">+ Add</button>
                        </form>
                    </div>

                    <!-- 4. Skills Section -->
                    <div class="bg-white p-6 rounded-2xl border border-slate-200 shadow-sm">
                        <div class="flex justify-between items-center mb-3">
                            <h4 class="text-sm font-bold text-slate-900 uppercase tracking-wider">Skills ({len(skills)})</h4>
                        </div>
                        <div class="flex flex-wrap gap-2 mb-3">
                            {' '.join([f"<span class='px-3 py-1 bg-purple-50 text-purple-700 border border-purple-200 rounded-full text-xs font-semibold'>{s}</span>" for s in skills]) if skills else "<p class='text-xs text-slate-400'>No skills yet.</p>"}
                        </div>
                        <form action="/admin/user/{user_id}/set-skills" method="POST" class="flex gap-2">
                            <input type="text" name="skills_csv" value="{', '.join(skills)}" placeholder="Flutter, Python, SQL, REST APIs (Comma separated)" class="flex-1 px-3 py-2 text-xs border rounded-lg outline-none focus:ring-2 focus:ring-teal-500">
                            <button type="submit" class="px-4 py-2 bg-purple-600 hover:bg-purple-700 text-white text-xs font-bold rounded-lg">Save Skills</button>
                        </form>
                    </div>

                    <!-- 5. Projects Section -->
                    <div class="bg-white p-6 rounded-2xl border border-slate-200 shadow-sm">
                        <div class="flex justify-between items-center mb-3">
                            <h4 class="text-sm font-bold text-slate-900 uppercase tracking-wider">Projects ({len(projects)})</h4>
                        </div>
                        {render_chips(projects, 'projects')}
                        <form action="/admin/user/{user_id}/add-item" method="POST" class="mt-3 flex gap-2">
                            <input type="hidden" name="field" value="projects">
                            <input type="text" name="entry" required placeholder="Project Name — Key Contribution (github.com/demo)" class="flex-1 px-3 py-2 text-xs border rounded-lg outline-none focus:ring-2 focus:ring-teal-500">
                            <button type="submit" class="px-4 py-2 bg-slate-900 hover:bg-teal-600 text-white text-xs font-bold rounded-lg">+ Add</button>
                        </form>
                    </div>
                </div>

                <!-- Right Col: Converted CV Evidence & Gap Analysis -->
                <div class="space-y-6">
                    <div class="bg-white p-6 rounded-2xl border border-slate-200 shadow-sm">
                        <div class="flex items-center justify-between mb-3">
                            <div class="flex items-center space-x-2">
                                <span class="w-2.5 h-2.5 rounded-full bg-teal-500"></span>
                                <h4 class="text-sm font-bold text-slate-900 uppercase tracking-wider">Career Roadmap (Readiness)</h4>
                            </div>
                            <form action="/admin/user/{user_id}/toggle-roadmap-form" method="POST">
                                <input type="hidden" name="show" value="{'false' if user.get('showCareerRoadmap', True) else 'true'}">
                                <button type="submit" class="px-3 py-1.5 {'bg-teal-600 hover:bg-teal-700' if not user.get('showCareerRoadmap', True) else 'bg-slate-800 hover:bg-slate-900'} text-white text-xs font-bold rounded-lg">
                                    {'Show Career Roadmap' if not user.get('showCareerRoadmap', True) else 'Hide Career Roadmap'}
                                </button>
                            </form>
                        </div>
                        <p class="text-xs text-slate-500 mb-3">Status: <span class="font-bold text-slate-800">{'Visible to User' if user.get('showCareerRoadmap', True) else 'Hidden from User'}</span></p>
                        {''.join([f"""
                        <div class='p-3 mb-2 rounded-lg bg-slate-50 border border-slate-200 text-xs'>
                            <form action='/admin/user/{user_id}/update-roadmap-step' method='POST' class='space-y-2'>
                                <input type='hidden' name='step_index' value='{idx}'>
                                <div class='flex gap-2'>
                                    <input type='text' name='title' value='{s.get("title", "")}' required class='flex-1 px-2 py-1.5 border rounded bg-white font-bold text-slate-800'>
                                    <input type='text' name='timeframe' value='{s.get("timeframe", "")}' class='w-28 px-2 py-1.5 border rounded bg-white text-teal-700 font-semibold'>
                                </div>
                                <input type='text' name='description' value='{s.get("description", "")}' required class='w-full px-2 py-1.5 border rounded bg-white text-slate-600'>
                                <div class='flex items-center justify-between pt-1'>
                                    <label class='flex items-center gap-1.5 text-slate-700 font-semibold'>
                                        <input type='checkbox' name='is_completed' {'checked' if s.get('isCompleted') else ''}>
                                        Completed
                                    </label>
                                    <div class='flex gap-2'>
                                        <button type='submit' class='px-3 py-1 bg-indigo-600 hover:bg-indigo-700 text-white font-bold rounded'>Update</button>
                                    </div>
                                </div>
                            </form>
                            <form action='/admin/user/{user_id}/delete-roadmap-step' method='POST' class='mt-1.5 text-right'>
                                <input type='hidden' name='step_index' value='{idx}'>
                                <button type='submit' class='px-3 py-1 bg-red-600 hover:bg-red-700 text-white font-bold rounded'>Delete</button>
                            </form>
                        </div>
                        """ for idx, s in enumerate(user.get('careerRoadmap', {}).get('steps') if isinstance(user.get('careerRoadmap'), dict) and user.get('careerRoadmap', {}).get('steps') else analyzer.generate_career_roadmap(projects, skills, user.get('targetRole', ''))['steps'])])}
                        <form action="/admin/user/{user_id}/add-roadmap-step" method="POST" class="mt-3 space-y-2">
                            <input type="text" name="title" required placeholder="Step Title (e.g. Build REST API)" class="w-full px-3 py-2 text-xs border rounded-lg outline-none focus:ring-2 focus:ring-teal-500">
                            <input type="text" name="description" required placeholder="Step Description" class="w-full px-3 py-2 text-xs border rounded-lg outline-none focus:ring-2 focus:ring-teal-500">
                            <div class="flex gap-2">
                                <input type="text" name="timeframe" value="Weeks 1–2" placeholder="Timeframe" class="flex-1 px-3 py-2 text-xs border rounded-lg outline-none focus:ring-2 focus:ring-teal-500">
                                <button type="submit" class="px-4 py-2 bg-teal-600 hover:bg-teal-700 text-white text-xs font-bold rounded-lg">+ Add Step</button>
                            </div>
                        </form>
                    </div>
                    <div class="bg-white p-6 rounded-2xl border border-slate-200 shadow-sm">
                        <div class="flex items-center space-x-2 mb-3">
                            <span class="w-2.5 h-2.5 rounded-full bg-indigo-600"></span>
                            <h4 class="text-sm font-bold text-slate-900 uppercase tracking-wider">Converted CV STAR Evidence</h4>
                        </div>
                        <p class="text-xs text-slate-500 mb-4">Automatically translated from projects into high-impact CV resume bullets:</p>
                        {cv_evidence_html if cv_evidence_html else "<p class='text-xs text-slate-400'>Add projects to see STAR evidence.</p>"}
                    </div>

                    <div class="bg-white p-6 rounded-2xl border border-slate-200 shadow-sm">
                        <h4 class="text-sm font-bold text-slate-900 uppercase tracking-wider mb-2">Recommended Skill Additions</h4>
                        <div class="space-y-2">
                            {' '.join([f"<div class='p-2.5 bg-amber-50 border border-amber-200 rounded-xl text-xs font-semibold text-amber-800 flex items-center space-x-2'><span>&bull;</span> <span>{g}</span></div>" for g in analysis.get('skill_gaps', [])]) if analysis.get('skill_gaps') else "<p class='text-xs text-slate-400'>No gaps detected.</p>"}
                        </div>
                    </div>
                </div>
            </div>
        </main>
    </body>
    </html>
    """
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

    internships = firebase_manager.get_opportunities("internship")
    freelance = firebase_manager.get_opportunities("freelance")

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

    template_path = os.path.join(os.path.dirname(__file__), "templates", "admin_jobs.html")
    with open(template_path, "r", encoding="utf-8") as f:
        html = f.read()
    html = (
        html.replace("__INTERNSHIPS_COUNT__", str(len(internships)))
        .replace("__INTERNSHIPS_ROWS__", render_rows(internships, "internship"))
        .replace("__FREELANCE_COUNT__", str(len(freelance)))
        .replace("__FREELANCE_ROWS__", render_rows(freelance, "freelance"))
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

@app.post("/api/match-jobs")
async def match_jobs(payload: Dict[str, Any]):
    kind = str(payload.get("kind") or "internship")
    skills = [str(s) for s in (payload.get("skills") or []) if str(s).strip()]
    target_role = str(payload.get("target_role") or "")
    opportunities = firebase_manager.get_opportunities(kind)
    matched = compute_job_matches(skills, opportunities, target_role)
    return {"status": "success", "kind": kind, "matches": matched}

if __name__ == "__main__":
    import uvicorn
    uvicorn.run("main:app", host="0.0.0.0", port=8000, reload=True)
