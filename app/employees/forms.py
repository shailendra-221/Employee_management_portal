from django import forms
from .models import Attendance, Department, Employee


class BootstrapMixin:
    def __init__(self, *args, **kwargs):
        super().__init__(*args, **kwargs)
        for field in self.fields.values():
            css = "form-select" if isinstance(field.widget, forms.Select) else "form-control"
            field.widget.attrs["class"] = css


class DepartmentForm(BootstrapMixin, forms.ModelForm):
    class Meta:
        model = Department
        fields = ["name", "description"]
        widgets = {"description": forms.Textarea(attrs={"rows": 3})}


class EmployeeForm(BootstrapMixin, forms.ModelForm):
    class Meta:
        model = Employee
        fields = ["employee_code", "first_name", "last_name", "email", "phone",
                  "department", "designation", "joining_date", "status"]
        widgets = {"joining_date": forms.DateInput(attrs={"type": "date"}, format="%Y-%m-%d")}


class AttendanceForm(BootstrapMixin, forms.ModelForm):
    class Meta:
        model = Attendance
        fields = ["employee", "date", "check_in", "check_out", "status"]
        widgets = {
            "date": forms.DateInput(attrs={"type": "date"}, format="%Y-%m-%d"),
            "check_in": forms.TimeInput(attrs={"type": "time"}, format="%H:%M"),
            "check_out": forms.TimeInput(attrs={"type": "time"}, format="%H:%M"),
        }

    def clean(self):
        cleaned = super().clean()
        cin, cout = cleaned.get("check_in"), cleaned.get("check_out")
        if cin and cout and cout < cin:
            raise forms.ValidationError("Check-out time cannot be earlier than check-in time.")
        return cleaned
