#!/usr/bin/env python
import os
import django

os.environ.setdefault('DJANGO_SETTINGS_MODULE', 'job_search.settings')
django.setup()

from api.models import Job, UserProfile, JobApplication, Portfolio

print("✓ All models imported successfully!")
print(f"Job model fields: {[f.name for f in Job._meta.get_fields()]}")
print(f"UserProfile model fields: {[f.name for f in UserProfile._meta.get_fields()]}")
