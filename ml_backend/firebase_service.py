import os
import json
import traceback
from typing import List, Dict, Any, Optional

import firebase_admin
from firebase_admin import credentials, firestore

PROJECT_ID = "sopaan-app-bae09"
SERVICE_ACCOUNT_FILE = os.path.join(os.path.dirname(__file__), "serviceAccountKey.json")

class FirebaseManager:
    def __init__(self):
        self.db = None
        self.is_connected = False
        self._init_firebase()

    def _init_firebase(self):
        try:
            if not firebase_admin._apps:
                if os.path.exists(SERVICE_ACCOUNT_FILE):
                    cred = credentials.Certificate(SERVICE_ACCOUNT_FILE)
                    firebase_admin.initialize_app(cred, {'projectId': PROJECT_ID})
                    print(f"[Firebase] Initialized with serviceAccountKey.json for {PROJECT_ID}")
                else:
                    # Initialize with project ID; works with ADC or default creds
                    firebase_admin.initialize_app(options={'projectId': PROJECT_ID})
                    print(f"[Firebase] Initialized with Project ID: {PROJECT_ID}")
            
            self.db = firestore.client()
            self.is_connected = True
        except Exception as e:
            print(f"[Firebase Warning] Not connected yet: {e}")
            self.is_connected = False

    def get_users(self) -> List[Dict[str, Any]]:
        users = []
        if self.is_connected and self.db:
            try:
                docs = self.db.collection('users').stream()
                for doc in docs:
                    data = doc.to_dict()
                    data['id'] = doc.id
                    users.append(data)
                return users
            except Exception as e:
                print(f"[Firebase Error] Fetch users failed: {e}")
        
        # Fallback to local admin_data.json
        local_data = self._read_local_data()
        return local_data.get("users", [])

    def get_user_by_id(self, user_id: str) -> Optional[Dict[str, Any]]:
        if self.is_connected and self.db:
            try:
                doc = self.db.collection('users').document(user_id).get()
                if doc.exists:
                    d = doc.to_dict()
                    d['id'] = doc.id
                    return d
            except Exception as e:
                print(f"[Firebase Error] Get user {user_id} failed: {e}")

        # Fallback local
        users = self.get_users()
        for u in users:
            if u.get('id') == user_id or u.get('uid') == user_id:
                return u
        return None

    def save_user_profile(self, user_id: str, profile_data: Dict[str, Any]) -> bool:
        """
        Saves user personal info and all profile sections:
        educationItems, experience, certifications, skills, projects
        """
        if self.is_connected and self.db:
            try:
                self.db.collection('users').document(user_id).set(profile_data, merge=True)
                print(f"[Firebase] Saved user {user_id} successfully.")
                return True
            except Exception as e:
                print(f"[Firebase Error] Save user {user_id} failed: {e}")

        # Update local storage as well
        local_data = self._read_local_data()
        users = local_data.setdefault("users", [])
        
        found = False
        for idx, u in enumerate(users):
            if u.get('id') == user_id or u.get('uid') == user_id:
                users[idx].update(profile_data)
                found = True
                break
        if not found:
            profile_data['id'] = user_id
            profile_data['uid'] = user_id
            users.insert(0, profile_data)

        self._write_local_data(local_data)
        return True

    def delete_user_item(self, user_id: str, field_key: str, item: str):
        if self.is_connected and self.db:
            try:
                self.db.collection('users').document(user_id).update({
                    field_key: firestore.ArrayRemove([item])
                })
            except Exception as e:
                print(f"[Firebase Error] Remove array item failed: {e}")

        # Update local
        user = self.get_user_by_id(user_id)
        if user and field_key in user and isinstance(user[field_key], list):
            user[field_key] = [x for x in user[field_key] if x != item]
            self.save_user_profile(user_id, user)

    def _read_local_data(self) -> Dict[str, Any]:
        data_file = os.path.join(os.path.dirname(__file__), "admin_data.json")
        if os.path.exists(data_file):
            try:
                with open(data_file, "r", encoding="utf-8") as f:
                    return json.load(f)
            except Exception:
                pass
        return {"users": []}

    def _write_local_data(self, data: Dict[str, Any]):
        data_file = os.path.join(os.path.dirname(__file__), "admin_data.json")
        with open(data_file, "w", encoding="utf-8") as f:
            json.dump(data, f, indent=2)

    def _collection_name(self, kind: str) -> str:
        if kind in ("job", "jobs"):
            return "jobs"
        if kind == "internship":
            return "internships"
        if kind in ("learning", "learning_plan", "learning_plans"):
            return "learning_plans"
        if kind in ("interview_question", "interview_questions"):
            return "interview_questions"
        return "freelance_projects"

    def get_opportunities(self, kind: str) -> List[Dict[str, Any]]:
        collection = self._collection_name(kind)
        if self.db is not None:
            try:
                docs = self.db.collection(collection).stream()
                items = []
                for d in docs:
                    item = d.to_dict() or {}
                    item["id"] = d.id
                    items.append(item)
                return items
            except Exception as e:
                print(f"[Firebase] Error reading {collection}: {e}")
        local = self._read_local_data()
        return list(local.get(collection, []))

    def add_opportunity(self, kind: str, item: Dict[str, Any]) -> str:
        collection = self._collection_name(kind)
        item_id = item.get("id") or os.urandom(6).hex()
        item["id"] = item_id
        if self.db is not None:
            try:
                self.db.collection(collection).document(item_id).set(item)
                return item_id
            except Exception as e:
                print(f"[Firebase] Error adding to {collection}: {e}")
        local = self._read_local_data()
        items = list(local.get(collection, []))
        items.append(item)
        local[collection] = items
        self._write_local_data(local)
        return item_id

    def delete_opportunity(self, kind: str, item_id: str):
        collection = self._collection_name(kind)
        if self.db is not None:
            try:
                self.db.collection(collection).document(item_id).delete()
                return
            except Exception as e:
                print(f"[Firebase] Error deleting from {collection}: {e}")
        local = self._read_local_data()
        items = [i for i in local.get(collection, []) if i.get("id") != item_id]
        local[collection] = items
        self._write_local_data(local)

firebase_manager = FirebaseManager()
