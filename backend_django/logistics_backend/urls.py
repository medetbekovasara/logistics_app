"""
URL configuration for logistics_backend project.

The `urlpatterns` list routes URLs to views. For more information please see:
    https://docs.djangoproject.com/en/5.2/topics/http/urls/
Examples:
Function views
    1. Add an import:  from my_app import views
    2. Add a URL to urlpatterns:  path('', views.home, name='home')
Class-based views
    1. Add an import:  from other_app.views import Home
    2. Add a URL to urlpatterns:  path('', Home.as_view(), name='home')
Including another URLconf
    1. Import the include() function: from django.urls import include, path
    2. Add a URL to urlpatterns:  path('blog/', include('blog.urls'))
"""
from django.contrib import admin
from django.urls import path, include
from django.conf import settings
from django.conf.urls.static import static
from rest_framework.routers import DefaultRouter
from api import views

router = DefaultRouter()
router.register(r'warehouses', views.WarehouseViewSet)
router.register(r'couriers', views.CourierViewSet)
router.register(r'courier-documents', views.CourierDocumentViewSet)
router.register(r'courier-status', views.CourierStatusViewSet)
router.register(r'orders', views.OrderViewSet)
router.register(r'package-batches', views.PackageBatchViewSet)
router.register(r'issues', views.IssueViewSet)

urlpatterns = [
    path("admin/", admin.site.urls),
    path("api/", include(router.urls)),
    path("api/login/", views.login_view),
    path("api/logout/", views.logout_view),
    path("api/me/", views.current_user_view),
    path("api/metrics/dashboard", views.metrics_dashboard),
    path("dashboard/", views.admin_dashboard, name='admin_dashboard'),
]

if settings.DEBUG:
    urlpatterns += static(settings.MEDIA_URL, document_root=settings.MEDIA_ROOT)
