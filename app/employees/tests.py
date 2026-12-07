import datetime

from django.contrib.auth import get_user_model
from django.test import TestCase
from django.urls import reverse

from .models import Attendance, Department, Employee


class PortalTests(TestCase):
    def setUp(self):
        get_user_model().objects.create_user("hr", password="StrongPass123")
        self.dept = Department.objects.create(name="IT")
        self.emp = Employee.objects.create(
            employee_code="E1", first_name="Asha", last_name="Rao", email="asha@x.com",
            department=self.dept, joining_date=datetime.date(2024, 1, 1))

    def login(self):
        self.client.login(username="hr", password="StrongPass123")

    def emp_data(self, **kw):
        d = dict(employee_code="E2", first_name="Ravi", last_name="Das", email="ravi@x.com",
                 phone="", department=self.dept.pk, designation="Dev",
                 joining_date="2024-02-01", status="active")
        d.update(kw)
        return d

    def test_valid_signin(self):
        r = self.client.post(reverse("login"), {"username": "hr", "password": "StrongPass123"})
        self.assertRedirects(r, "/")

    def test_wrong_password(self):
        r = self.client.post(reverse("login"), {"username": "hr", "password": "nope"})
        self.assertEqual(r.status_code, 200)
        self.assertContains(r, "did not match")

    def test_pages_need_login(self):
        for name in ["dashboard", "employee_list", "department_list", "attendance_list"]:
            r = self.client.get(reverse(name))
            self.assertEqual(r.status_code, 302)
            self.assertIn("/login/", r["Location"])

    def test_pages_render(self):
        self.login()
        for name in ["dashboard", "employee_list", "department_list", "attendance_list",
                     "employee_add", "attendance_add", "department_add"]:
            self.assertEqual(self.client.get(reverse(name)).status_code, 200, name)

    def test_employee_crud(self):
        self.login()
        self.client.post(reverse("employee_add"), self.emp_data())
        e = Employee.objects.get(employee_code="E2")
        self.client.post(reverse("employee_edit", args=[e.pk]), self.emp_data(designation="Lead"))
        e.refresh_from_db()
        self.assertEqual(e.designation, "Lead")
        self.client.post(reverse("employee_delete", args=[e.pk]))
        self.assertFalse(Employee.objects.filter(pk=e.pk).exists())

    def test_employee_search(self):
        self.login()
        self.assertContains(self.client.get(reverse("employee_list"), {"q": "asha"}), "Asha")
        self.assertContains(self.client.get(reverse("employee_list"), {"q": "zzz"}), "No employees found")

    def test_department_delete_keeps_employee(self):
        self.login()
        self.client.post(reverse("department_delete", args=[self.dept.pk]))
        self.emp.refresh_from_db()
        self.assertIsNone(self.emp.department)

    def test_one_attendance_per_day(self):
        self.login()
        data = {"employee": self.emp.pk, "date": "2025-01-10", "status": "present"}
        self.client.post(reverse("attendance_add"), data)
        r = self.client.post(reverse("attendance_add"), data)
        self.assertEqual(r.status_code, 200)
        self.assertEqual(Attendance.objects.count(), 1)

    def test_checkout_before_checkin(self):
        self.login()
        r = self.client.post(reverse("attendance_add"), {
            "employee": self.emp.pk, "date": "2025-01-11", "status": "present",
            "check_in": "10:00", "check_out": "09:00"})
        self.assertContains(r, "cannot be earlier")
        self.assertEqual(Attendance.objects.count(), 0)

    def test_health_endpoint(self):
        r = self.client.get(reverse("health"))
        self.assertEqual(r.status_code, 200)
        self.assertEqual(r.content, b"ok")
