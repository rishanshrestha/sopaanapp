from typing import List, Optional
from pydantic import BaseModel, Field


class AnalysisRequest(BaseModel):
    user_id: Optional[str] = "guest"
    projects: List[str] = Field(default_factory=list)
    skills: List[str] = Field(default_factory=list)
    target_role: str = ""


class ConvertCVRequest(BaseModel):
    projects: List[str] = Field(default_factory=list)


class SyncProfileRequest(BaseModel):
    uid: str
    displayName: Optional[str] = ""
    email: Optional[str] = ""
    targetRole: Optional[str] = ""
    skills: List[str] = Field(default_factory=list)
    projects: List[str] = Field(default_factory=list)


class RoadmapStep(BaseModel):
    title: str
    description: str
    timeframe: str
    isCompleted: bool = False


class CareerRoadmapResponse(BaseModel):
    targetRole: str
    readinessScore: int
    readinessLevel: str
    steps: List[RoadmapStep]
