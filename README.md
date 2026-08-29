<div align="center">

# 📄 DocControl n8n

### Plataforma de control documental y automatización de procesos

**n8n · PostgreSQL · Docker · Automatización · Cumplimiento · Gestión documental**

</div>

---

## ¿Qué es DocControl?

DocControl es un proyecto orientado a organizar, controlar y automatizar procesos documentales utilizando n8n como motor de automatización y una base de datos estructurada para usuarios, documentos, reglas y recursos.

La idea es transformar tareas documentales repetitivas en flujos controlados, trazables y más fáciles de mantener.

## Qué incluye

- Esquemas SQL para recursos, documentos, usuarios y reglas.
- Flujos de automatización con n8n.
- Interfaz web para operación y consulta.
- Configuración mediante Docker Compose.
- Guía de puesta en producción.
- Componentes para cumplimiento y exportación de información.
- Estructura preparada para crecer hacia despliegues más avanzados.

## Estructura general

```text
doccontrol-n8n/
├── docker-compose.yml          Entorno principal de despliegue
├── doccontrol_frontend.html    Interfaz web
├── GUIA_PRODUCCION.md          Guía para puesta en producción
├── *_schema_*.sql              Estructura de base de datos
├── compliance_export.json      Datos y configuración de cumplimiento
├── helm/                       Recursos para despliegues orquestados
└── scripts y utilidades        Herramientas de soporte y mantenimiento
```

## Objetivo

El proyecto busca resolver problemas habituales de gestión documental:

- información distribuida;
- procesos manuales difíciles de auditar;
- falta de seguimiento;
- tareas repetitivas;
- necesidad de aplicar reglas de negocio de manera consistente;
- integración entre documentos, usuarios y automatizaciones.

## Tecnologías

- **n8n** para automatización de procesos.
- **PostgreSQL/SQL** para persistencia y estructura de datos.
- **Docker** para facilitar el despliegue.
- **HTML/JavaScript** para la interfaz.
- **Helm** para escenarios de despliegue más avanzados.

## Puesta en producción

La documentación específica se encuentra en:

[`GUIA_PRODUCCION.md`](GUIA_PRODUCCION.md)

Antes de desplegar en un entorno real, revisar variables de entorno, credenciales, permisos, copias de seguridad y exposición de servicios.

## Seguridad

No se deben publicar credenciales, secretos, tokens, direcciones internas sensibles ni información documental real dentro del repositorio.

Las variables privadas deben mantenerse fuera del control de versiones y administrarse mediante mecanismos seguros.

## Qué demuestra este proyecto

DocControl combina:

**Automatización · Gestión documental · Bases de datos · Integración · Infraestructura · Operaciones IT**

---

<div align="center">

**Desarrollado por [Douglas Verón](https://github.com/dveronm21)**

*Infraestructura · Redes · Ciberseguridad · Automatización · Ingeniería de software*

</div>
