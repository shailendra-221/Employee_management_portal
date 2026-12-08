from django.contrib import messages
from django.contrib.auth.mixins import LoginRequiredMixin
from django.db import connection
from django.db.models import Count, Q
from django.http import HttpResponse
from django.urls import reverse_lazy
from django.utils import timezone
from django.views.generic import CreateView, DeleteView, ListView, TemplateView, UpdateView

from .forms import AttendanceForm, DepartmentForm, EmployeeForm
from .models import Attendance, Department, Employee


def health(request):
    """Public URL used by Nagios. Proves the web layer AND the database work."""
    try:
        with connection.cursor() as cursor:
            cursor.execute("SELECT 1")
            cursor.fetchone()
    except Exception:
        return HttpResponse("database error", status=503, content_type="text/plain")
    return HttpResponse("ok", content_type="text/plain")


class Dashboard(LoginRequiredMixin, TemplateView):
    template_name = "dashboard.html"

    def get_context_data(self, **kwargs):
        ctx = super().get_context_data(**kwargs)
        today = timezone.localdate()
        by_status = {r["status"]: r["n"] for r in
                     Attendance.objects.filter(date=today).values("status").annotate(n=Count("id"))}
        ctx.update(
            total_employees=Employee.objects.count(),
            active_employees=Employee.objects.filter(status="active").count(),
            total_departments=Department.objects.count(),
            today=today,
            att_present=by_status.get("present", 0),
            att_late=by_status.get("late", 0),
            att_absent=by_status.get("absent", 0),
            att_leave=by_status.get("leave", 0),
            headcount=Department.objects.annotate(n=Count("employees")).order_by("-n", "name"),
            latest=Attendance.objects.select_related("employee")[:8],
        )
        return ctx


class FormPage(LoginRequiredMixin):
    """Shared behaviour: generic form template, title and success message."""
    template_name = "form.html"
    title = ""
    message = "Saved."

    def get_context_data(self, **kwargs):
        ctx = super().get_context_data(**kwargs)
        ctx["title"] = self.title
        ctx["cancel_url"] = self.success_url
        return ctx

    def form_valid(self, form):
        messages.success(self.request, self.message)
        return super().form_valid(form)


class DeletePage(LoginRequiredMixin, DeleteView):
    template_name = "confirm_delete.html"

    def get_context_data(self, **kwargs):
        ctx = super().get_context_data(**kwargs)
        ctx["cancel_url"] = self.success_url
        return ctx

    def form_valid(self, form):
        messages.success(self.request, "Deleted.")
        return super().form_valid(form)


# ---- Employees
class EmployeeList(LoginRequiredMixin, ListView):
    model = Employee
    template_name = "employee_list.html"
    context_object_name = "employees"

    def get_queryset(self):
        qs = Employee.objects.select_related("department")
        q = self.request.GET.get("q", "").strip()
        if q:
            qs = qs.filter(Q(first_name__icontains=q) | Q(last_name__icontains=q) |
                           Q(employee_code__icontains=q) | Q(email__icontains=q))
        return qs

    def get_context_data(self, **kwargs):
        ctx = super().get_context_data(**kwargs)
        ctx["q"] = self.request.GET.get("q", "")
        return ctx


class EmployeeCreate(FormPage, CreateView):
    model, form_class = Employee, EmployeeForm
    success_url = reverse_lazy("employee_list")
    title, message = "Add employee", "Employee added."


class EmployeeUpdate(FormPage, UpdateView):
    model, form_class = Employee, EmployeeForm
    success_url = reverse_lazy("employee_list")
    title, message = "Edit employee", "Employee updated."


class EmployeeDelete(DeletePage):
    model = Employee
    success_url = reverse_lazy("employee_list")


# ---- Departments
class DepartmentList(LoginRequiredMixin, ListView):
    template_name = "department_list.html"
    context_object_name = "departments"

    def get_queryset(self):
        return Department.objects.annotate(n=Count("employees"))


class DepartmentCreate(FormPage, CreateView):
    model, form_class = Department, DepartmentForm
    success_url = reverse_lazy("department_list")
    title, message = "Add department", "Department added."


class DepartmentUpdate(FormPage, UpdateView):
    model, form_class = Department, DepartmentForm
    success_url = reverse_lazy("department_list")
    title, message = "Edit department", "Department updated."


class DepartmentDelete(DeletePage):
    model = Department
    success_url = reverse_lazy("department_list")


# ---- Attendance
class AttendanceList(LoginRequiredMixin, ListView):
    template_name = "attendance_list.html"
    context_object_name = "records"

    def get_queryset(self):
        qs = Attendance.objects.select_related("employee")
        date = self.request.GET.get("date")
        emp = self.request.GET.get("employee")
        if date:
            qs = qs.filter(date=date)
        if emp:
            qs = qs.filter(employee_id=emp)
        return qs[:200]

    def get_context_data(self, **kwargs):
        ctx = super().get_context_data(**kwargs)
        ctx["employees"] = Employee.objects.all()
        ctx["f_date"] = self.request.GET.get("date", "")
        ctx["f_emp"] = self.request.GET.get("employee", "")
        return ctx


class AttendanceCreate(FormPage, CreateView):
    model, form_class = Attendance, AttendanceForm
    success_url = reverse_lazy("attendance_list")
    title, message = "Record attendance", "Attendance recorded."


class AttendanceUpdate(FormPage, UpdateView):
    model, form_class = Attendance, AttendanceForm
    success_url = reverse_lazy("attendance_list")
    title, message = "Edit attendance", "Attendance updated."


class AttendanceDelete(DeletePage):
    model = Attendance
    success_url = reverse_lazy("attendance_list")
