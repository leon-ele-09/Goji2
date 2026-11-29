import os
import uuid
from datetime import datetime, timedelta, timezone

from locust import HttpUser, SequentialTaskSet, between, task


DEFAULT_HOST = os.getenv("GOJI_BASE_URL", "http://localhost:8080")


def iso_in_minutes(minutes):
    return (datetime.now(timezone.utc) + timedelta(minutes=minutes)).isoformat()


class GojiEndToEndFlow(SequentialTaskSet):
    def on_start(self):
        self.user_id = None
        self.project_id = None
        self.task_id = None
        self.alarm_ids = []

    def _status_matches(self, response, expected, request_name):
        if response.status_code in expected:
            return True

        response.failure(
            f"{request_name}: expected status {sorted(expected)}, "
            f"got {response.status_code} - {response.text[:300]}"
        )
        return False

    def _single_alarm_cancel(self, alarm_id, expected):
        request_name = "POST /alarms/{id}/cancel"
        with self.client.post(
            f"/alarms/{alarm_id}/cancel",
            name=request_name,
            catch_response=True,
        ) as response:
            if not self._status_matches(response, expected, request_name):
                return
            response.success()

    @task
    def create_user(self):
        self.project_id = None
        self.task_id = None
        self.alarm_ids = []
        self.user_id = None

        unique = uuid.uuid4().hex
        payload = {
            "name": f"Load Test User {unique}",
            "email": f"loadtest+{unique}@example.com",
        }

        with self.client.post(
            "/users",
            json=payload,
            name="POST /users",
            catch_response=True,
        ) as response:
            if not self._status_matches(response, {201}, "POST /users"):
                return

            try:
                self.user_id = response.json()["id"]
            except (KeyError, ValueError) as exc:
                response.failure(f"POST /users: invalid response body: {exc}")
                return

            response.success()

    @task
    def create_project(self):
        if not self.user_id:
            return

        unique = uuid.uuid4().hex
        payload = {
            "name": f"Load Test Project {unique}",
            "businessKey": f"LT-{unique[:12]}",
            "ownerUserId": self.user_id,
        }

        with self.client.post(
            "/projects",
            json=payload,
            name="POST /projects",
            catch_response=True,
        ) as response:
            if not self._status_matches(response, {201}, "POST /projects"):
                return

            try:
                body = response.json()
            except ValueError as exc:
                response.failure(f"POST /projects: invalid response body: {exc}")
                return

            if self.user_id not in body.get("userIds", []):
                response.failure("POST /projects: owner user is not a project member")
                return

            self.project_id = body.get("id")
            if not self.project_id:
                response.failure("POST /projects: response has no id")
                return

            response.success()

    @task
    def add_user_to_project(self):
        if not self.project_id or not self.user_id:
            return

        unique = uuid.uuid4().hex
        create_payload = {
            "name": f"Load Test Member {unique}",
            "email": f"loadtest-member+{unique}@example.com",
        }

        with self.client.post(
            "/users",
            json=create_payload,
            name="POST /users",
            catch_response=True,
        ) as response:
            if not self._status_matches(response, {201}, "POST /users"):
                return

            try:
                member_id = response.json()["id"]
            except (KeyError, ValueError) as exc:
                response.failure(f"POST /users: invalid response body: {exc}")
                return

            response.success()

        add_payload = {
            "requestingUserId": self.user_id,
            "userIdToAdd": member_id,
        }

        with self.client.post(
            f"/projects/{self.project_id}/users",
            json=add_payload,
            name="POST /projects/{id}/users",
            catch_response=True,
        ) as response:
            if not self._status_matches(response, {200}, "POST /projects/{id}/users"):
                return
            response.success()

    @task
    def create_task(self):
        if not self.project_id or not self.user_id:
            return

        payload = {
            "name": f"Load Test Task {uuid.uuid4().hex}",
            "projectId": self.project_id,
            "assigneeId": self.user_id,
            "description": "Task created by the Locust end-to-end flow",
            "status": "To Do",
            "priority": "Medium",
        }

        with self.client.post(
            "/tasks",
            json=payload,
            name="POST /tasks",
            catch_response=True,
        ) as response:
            if not self._status_matches(response, {201}, "POST /tasks"):
                return

            try:
                self.task_id = response.json()["id"]
            except (KeyError, ValueError) as exc:
                response.failure(f"POST /tasks: invalid response body: {exc}")
                return

            response.success()

    @task
    def create_alarms(self):
        if not self.task_id or not self.user_id:
            return

        for minutes_ahead in (2, 3):
            payload = {
                "taskItemId": self.task_id,
                "userId": self.user_id,
                "triggerAt": iso_in_minutes(minutes_ahead),
            }

            with self.client.post(
                "/alarms",
                json=payload,
                name="POST /alarms",
                catch_response=True,
            ) as response:
                if not self._status_matches(response, {201}, "POST /alarms"):
                    return

                try:
                    self.alarm_ids.append(response.json()["id"])
                except (KeyError, ValueError) as exc:
                    response.failure(f"POST /alarms: invalid response body: {exc}")
                    return

                response.success()

    @task
    def read_user(self):
        if not self.user_id:
            return

        with self.client.get(
            f"/users/{self.user_id}",
            name="GET /users/{id}",
            catch_response=True,
        ) as response:
            if not self._status_matches(response, {200}, "GET /users/{id}"):
                return
            response.success()

    @task
    def read_project(self):
        if not self.project_id:
            return

        with self.client.get(
            f"/projects/{self.project_id}",
            name="GET /projects/{id}",
            catch_response=True,
        ) as response:
            if not self._status_matches(response, {200}, "GET /projects/{id}"):
                return
            response.success()

    @task
    def read_task(self):
        if not self.task_id:
            return

        with self.client.get(
            f"/tasks/{self.task_id}",
            name="GET /tasks/{id}",
            catch_response=True,
        ) as response:
            if not self._status_matches(response, {200}, "GET /tasks/{id}"):
                return
            response.success()

    @task
    def list_tasks_by_project(self):
        if not self.project_id:
            return

        with self.client.get(
            "/tasks",
            params={"projectId": self.project_id},
            name="GET /tasks?projectId=...",
            catch_response=True,
        ) as response:
            if not self._status_matches(response, {200}, "GET /tasks?projectId=..."):
                return
            response.success()

    @task
    def read_alarm(self):
        if not self.alarm_ids:
            return

        with self.client.get(
            f"/alarms/{self.alarm_ids[0]}",
            name="GET /alarms/{id}",
            catch_response=True,
        ) as response:
            if not self._status_matches(response, {200}, "GET /alarms/{id}"):
                return
            response.success()

    @task
    def list_alarms_by_task(self):
        if not self.task_id:
            return

        with self.client.get(
            "/alarms",
            params={"taskItemId": self.task_id},
            name="GET /alarms?taskItemId=...",
            catch_response=True,
        ) as response:
            if not self._status_matches(response, {200}, "GET /alarms?taskItemId=..."):
                return
            response.success()

    @task
    def cancel_alarms(self):
        if not self.alarm_ids:
            return

        self._single_alarm_cancel(self.alarm_ids[0], {200})
        self._single_alarm_cancel(self.alarm_ids[0], {200, 409})

        for alarm_id in self.alarm_ids[1:]:
            self._single_alarm_cancel(alarm_id, {200, 409})

    @task
    def check_health(self):
        with self.client.get(
            "/health",
            name="GET /health",
            catch_response=True,
        ) as response:
            if not self._status_matches(response, {200}, "GET /health"):
                return
            response.success()


class GojiApiUser(HttpUser):
    host = DEFAULT_HOST
    wait_time = between(1, 3)
    tasks = [GojiEndToEndFlow]
