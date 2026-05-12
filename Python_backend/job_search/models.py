from django.db import models
from django.conf import settings
from django.contrib.auth.models import AbstractUser
from django.utils import timezone

User = settings.AUTH_USER_MODEL

class User(AbstractUser):
    USER_TYPE_CHOICES = (
        ('employer', 'Employer'),
        ('artisan', 'Artisan'),
    )
    firebase_uid = models.CharField(max_length=255, unique=True, null=True, blank=True)
    user_type = models.CharField(max_length=10, choices=USER_TYPE_CHOICES, null=True, blank=True)
    full_name = models.CharField(max_length=255, null=True, blank=True)
    phone = models.CharField(max_length=20, null=True, blank=True)
    location = models.CharField(max_length=255, null=True, blank=True)
    fcm_token = models.TextField(null=True, blank=True)

class Job(models.Model):
    employer = models.ForeignKey(User, on_delete=models.CASCADE)
    title = models.CharField(max_length=255)
    description = models.TextField()
    location = models.CharField(max_length=255)
    deadline = models.DateField()
    created_at = models.DateTimeField(auto_now_add=True)

    def is_expiring_soon(self):
        return (self.deadline - timezone.now().date()).days <= 2

class Application(models.Model):
    job = models.ForeignKey(Job, on_delete=models.CASCADE)
    artisan = models.ForeignKey(User, on_delete=models.CASCADE)
    status = models.CharField(
        max_length=20,
        choices=[
            ('applied', 'Applied'),
            ('accepted', 'Accepted'),
            ('rejected', 'Rejected'),
        ],
        default='applied'
    )
    applied_at = models.DateTimeField(auto_now_add=True)

class Portfolio(models.Model):
    artisan = models.ForeignKey(User, on_delete=models.CASCADE)
    title = models.CharField(max_length=255)
    image_url = models.URLField(null=True, blank=True)
    proof_url = models.URLField(null=True, blank=True)
    image = models.ImageField(upload_to='portfolio/', null=True, blank=True)
    work_in_progress = models.ImageField(upload_to='portfolio/proof/', null=True, blank=True)
    is_verified = models.BooleanField(default=False)
    created_at = models.DateTimeField(auto_now_add=True)