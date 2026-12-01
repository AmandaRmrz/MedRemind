# 💊 MedRemind - Control de Medicamentos y Citas Médicas en iOS

**MedRemind** es una aplicación móvil desarrollada en SwiftUI y conectada a Firebase para el seguimiento diario de tratamientos médicos y citas médicas. Permite llevar un control ordenado de las tomas diarias, evitar registros duplicados o sobredosis y sincronizar la información en la nube en tiempo real, ya sea para uso personal o familiar/cuidador.

Proyecto desarrollado para la asignatura **ETPS4** (Normas y Estándares Internacionales) - Universidad Tecnológica de El Salvador.

---

## 🚀 Características Principales

* **Autenticación y Perfiles de Usuario:** Registro e inicio de sesión mediante Firebase Authentication con mensajes de validación y error traducidos al español, permitiendo elegir entre perfil Personal o Familiar / Cuidador.
* **Gestión de Tratamientos y Categorías (CRUD):**
  * **Horarios Flexibles:** Programación por intervalos de horas (1 a 24 h) o por momento del día con selectores de 0, 1 o 2 tomas para la mañana y la noche dentro de ventanas horarias configurables.
  * **Control Anti-Sobredosis:** Cálculo automático del límite diario (`dailyMaxDoses`) que bloquea tomas excedentes y oculta dosis vencidas al superar su rango horario.
  * **Categorías Personalizadas:** Creación, filtrado y eliminación de categorías terapéuticas propias en Cloud Firestore.
* **Agenda de Hoy Reactiva (`AgendaHoyView`):** Saludo personalizado con el nombre completo del usuario, visualización prioritaria de la próxima cita médica más cercana y botones rápidos para Tomar dosis, Omitir o Deshacer registros marcados por error.
* **Control de Citas Médicas (`CitasMedicasView`):** Agendamiento cronológico de consultas médicas con filtros por estado (Todas, Pendiente, Asistida, Cancelada) y actualización rápida de asistencia.
* **Historial Filtrable (`HistorialView`):** Consulta de registros históricos de tomas y citas con filtros combinables por estado, categoría y fecha exacta.
* **Sincronización en Tiempo Real:** Actualización instantánea entre vistas y base de datos mediante cuatro listeners simultáneos (`addSnapshotListener`) segmentados por `userId`.

---

## 🛠️ Tecnologías Utilizadas

* **Lenguaje:** Swift 5
* **Frameworks UI:** SwiftUI (`@StateObject`, `@ObservedObject`, `@Published`)
* **Arquitectura:** MVVM (Model - View - ViewModel)
* **Backend y Base de Datos:** Firebase Authentication & Cloud Firestore
* **Gestión de Dependencias:** Swift Package Manager (SPM)
* **Control de Versiones:** Git & GitHub
  
---

## 📱 Capturas de Pantalla

| Inicio de Sesión | Agenda de Hoy | Tratamientos | Citas Médicas | Historial |
| :---: | :---: | :---: | :---: | :---: |
| ![Login](inicioDeSesion.png) | ![Agenda](agendaDeHoy.png) | ![Tratamientos](tratamientos.png) | ![Citas](citasMedicas.png) | ![Historial](historial.png) |

