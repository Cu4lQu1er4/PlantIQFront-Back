from django.urls import path, include
from rest_framework.routers import DefaultRouter
from rest_framework.views import APIView
from rest_framework.response import Response
from .views import (
    SensorViewSet, 
    ProgramacionRiegoViewSet,
    RegisterView,
    AccesoValidateView,
    CustomLoginView,
    UserDetailView,
    UserDetailView1,
    ProgramacionRiegoAdminViewSet,
    ActivarCuentaView,
    RegistroRiegoViewSet,
    LecturasHumedadList,
    EstadisticasHumedadSemanal,
    CultivoViewSet,
    LogoutView,
    InfoFincaView,
    InfoFincaEditarView,
    UserUpdateView
)
from rest_framework_simplejwt.views import TokenRefreshView
from . import views  # Importa views para funciones como bomba_handler y receive_lectura_sensor
from django.conf import settings
from django.conf.urls.static import static


# Router para ViewSets automáticos (crea rutas como /programacion_riego/ para GET/POST)
router = DefaultRouter()
router.register(r'sensores', SensorViewSet, basename='sensor')  # /api/sensores/
router.register(r'programacion_riego', ProgramacionRiegoViewSet, basename='programacion_riego')  # ¡CLAVE PARA ESP32: /api/programacion_riego/ (underscore) - GET lista activas
router.register(r'programacion_riego_admin', ProgramacionRiegoAdminViewSet, basename='programacionriegoadmin')  # /api/programacion_riego_admin/
router.register(r'registro_riego', RegistroRiegoViewSet, basename='registro_riego')  # /api/registro_riego/
router.register(r'cultivos', CultivoViewSet, basename='cultivo')  # /api/cultivos/

class ApiRootView(APIView):
    def get(self, request, format=None):
        return Response({
            'register': request.build_absolute_uri('register/'),
            'login': request.build_absolute_uri('login/'),
            'token_refresh': request.build_absolute_uri('token/refresh/'),
            'sensores': request.build_absolute_uri('sensores/'),
            'datos': request.build_absolute_uri('usuario-actual/'),
            'datos1': request.build_absolute_uri('usuario-actual1/'),
            'programacion_riego': request.build_absolute_uri('programacion_riego/'),  # Para ESP32: programaciones activas
            'programacion_riego_admin': request.build_absolute_uri('programacion_riego_admin/'),
            'registro_riego': request.build_absolute_uri('registro_riego/'),
            'lecturas_humedad': request.build_absolute_uri('lecturas_humedad/'),
            'estadisticas_humedad_semanal': request.build_absolute_uri('estadisticas_humedad_semanal/'),
            'cultivos': request.build_absolute_uri('cultivos/'),
            'infoFinca': request.build_absolute_uri('infoFinca/'),
            'info_finca_editar': request.build_absolute_uri('info_finca/editar/'),
            'usuario-actual-editar': request.build_absolute_uri('usuario-actual/editar/'),
            # Rutas para ESP32 (para referencia)
            'bomba': request.build_absolute_uri('bomba/'),  # GET/POST estado bomba
            'humedad': request.build_absolute_uri('humedad/'),  # POST lecturas sensor
        })

urlpatterns = [
    # Root API (lista de endpoints)
    path('', ApiRootView.as_view(), name='api-root'),          
    
    # Auth y usuarios
    path('register/', RegisterView.as_view(), name='register'), 
    path('login/', CustomLoginView.as_view(), name='login'),          
    path('token/refresh/', TokenRefreshView.as_view(), name='token_refresh'),  
    path('api/acceso-validate/', AccesoValidateView.as_view(), name='acceso-validate'),
    path('usuario-actual/', UserDetailView.as_view(), name='usuario-actual'),
    path('usuario-actual1/', UserDetailView1.as_view(), name='usuario-actual1'),
    path('activar-cuenta/<uuid:token>/', ActivarCuentaView.as_view(), name='activar-cuenta'),
    path('logout/', LogoutView.as_view(), name='logout'),
    
    # Datos finca y usuarios
    path('infoFinca/', InfoFincaView.as_view(), name='infoFinca'),
    path('info_finca/editar/', InfoFincaEditarView.as_view(), name='info_finca_editar'),
    path('usuario-actual/editar/', UserUpdateView.as_view(), name='usuario-actual-editar'),
    
    # Lecturas y estadísticas (GET)
    path('lecturas_humedad/', LecturasHumedadList.as_view(), name='lecturas-humedad'),  # GET lista lecturas
    path('estadisticas_humedad_semanal/', EstadisticasHumedadSemanal.as_view(), name='estadisticas-humedad-semanal'),
    
    # ¡RUTAS PARA ESP32 - MANUALES (funciones @api_view)
    path('bomba/', views.bomba_handler, name='bomba_handler'),  # GET/POST /api/bomba/ - Estado bomba (ya funciona: 200 OK)
    path('humedad/', views.receive_lectura_sensor, name='receive_lectura_sensor'),  # POST /api/humedad/ - Crear LecturaSensor (fix para 404)

    path('update-avatar/', views.UpdateAvatarView.as_view(), name='update-avatar'),
    
    # Opcional: Si quieres ruta con hyphen para programación (para coincidir con ESP32 sin cambiar código C++)
    # path('programacion-riego/', views.ProgramacionRiegoViewSet.as_view({'get': 'list'}), name='programacion_riego_hyphen'),  # GET /api/programacion-riego/ (hyphen) - Lista activas
    
    # Incluye rutas automáticas del router AL FINAL (para ViewSets como programacion_riego)
    path('', include(router.urls)),  # Crea /api/programacion_riego/ (underscore) para GET programaciones activas
]

if settings.DEBUG:
    urlpatterns += static(settings.MEDIA_URL, document_root=settings.MEDIA_ROOT)
