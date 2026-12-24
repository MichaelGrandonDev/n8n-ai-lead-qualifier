# Post para LinkedIn

## Texto listo para publicar

```
Cuando alguien pide turno o presupuesto, normalmente escribe a varios lugares a la vez. Si nadie responde rápido, muchas veces termina con quien contestó primero.

Armé un proyecto para resolver eso: un sistema de calificación de leads con IA hecho en n8n.

¿Cómo funciona?
📩 Un formulario envía el lead a un webhook.
✅ Un nodo en JavaScript limpia y valida los datos (email, teléfono, campos vacíos). Si algo está mal, responde 400 con el detalle.
🤖 OpenAI califica el lead y devuelve un JSON con score de 0 a 100, prioridad, intención y una respuesta sugerida.
🛡️ Otro nodo en JavaScript lee esa respuesta con try/catch: si la IA devuelve algo mal formado, el flujo no se cae y el lead queda para revisión manual.
📊 Cada lead queda registrado en Google Sheets, que funciona como un CRM simple.
🔥 Si el score es 70 o más, el equipo recibe una alerta en Slack y el lead un email con link para agendar.
🌱 Si es tibio o frío, recibe un email de seguimiento personalizado.

Como vengo de QA, sumé un script de smoke tests que prueba tres escenarios (lead caliente, lead tibio y email inválido) y verifica los códigos HTTP 200 y 400. También agregué un workflow aparte que avisa en Slack si alguna ejecución falla.

Es un flujo pensado para clínicas, consultorios, centros terapéuticos, agencias y pymes de servicios que reciben consultas y no quieren perderlas por demoras.

👉 Repo en GitHub: [Link al repo en GitHub]

Si tu equipo pierde consultas por falta de seguimiento, o si estás buscando a alguien para QA y automatización, escribime por mensaje directo.

#n8n #automatizacion #QA #JavaScript #InteligenciaArtificial #NoCode #Leads
```

## Qué captura adjuntar

1. **Captura principal:** el canvas de n8n completo, con las tres notas de colores (*Ingesta y validación*, *Scoring con IA*, *CRM y enrutamiento*). Alejá el zoom hasta que se vea todo el flujo de izquierda a derecha y ocultá los paneles laterales para que quede limpio.
2. **Opcional (segunda imagen o carrusel):** la ejecución de un lead caliente mostrando la fila nueva en Google Sheets y la alerta en Slack, o la salida del script `./scripts/test-webhook.sh` con los 3 casos en PASS. Muestra que el flujo funciona y que fue probado.
