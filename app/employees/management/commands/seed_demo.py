import datetime

from django.core.management.base import BaseCommand
from django.utils import timezone

from employees.models import Attendance, Department, Employee

DEPTS = {"Engineering": "Builds and runs the product", "Human Resources": "People and hiring",
         "Finance": "Accounts and payroll", "Operations": "Infrastructure and support"}
PEOPLE = [
    ("E001", "Aarav", "Sharma", "Engineering", "Backend Developer"),
    ("E002", "Priya", "Verma", "Engineering", "DevOps Engineer"),
    ("E003", "Rohan", "Gupta", "Human Resources", "HR Manager"),
    ("E004", "Simran", "Kaur", "Finance", "Accountant"),
    ("E005", "Karan", "Singh", "Operations", "System Administrator"),
    ("E006", "Neha", "Joshi", "Engineering", "QA Engineer"),
]


class Command(BaseCommand):
    help = "Load demo data (safe to run repeatedly)."

    def handle(self, *args, **opts):
        depts = {n: Department.objects.get_or_create(name=n, defaults={"description": d})[0]
                 for n, d in DEPTS.items()}
        today = timezone.localdate()
        for i, (code, fn, ln, dept, role) in enumerate(PEOPLE):
            emp, _ = Employee.objects.get_or_create(employee_code=code, defaults=dict(
                first_name=fn, last_name=ln, email=f"{fn.lower()}.{ln.lower()}@example.com",
                department=depts[dept], designation=role,
                joining_date=datetime.date(2024, 1, 1) + datetime.timedelta(days=30 * i)))
            Attendance.objects.get_or_create(employee=emp, date=today, defaults=dict(
                status="late" if i == 3 else "present",
                check_in=datetime.time(9, 45 if i == 3 else 5), check_out=datetime.time(18, 0)))
        self.stdout.write("Demo data ready.")
