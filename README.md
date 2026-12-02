# AppPrecios

AppPrecios estima lo que cuesta tu lista del super en la tienda más cercana para la que ya hay precios. En este MVP todo ocurre en el iPhone: escaneas un ticket, corriges los datos y la app guarda productos, precios, cantidades, tienda, fecha, descuento y, si hace falta, una ubicación.

No hay cuenta ni servidor. Otro teléfono todavía no ve tus precios. Ese es el paso de producción de más abajo.

## Qué puedes hacer

- Ver una lista de prueba de cuatro productos y el total en la tienda más cercana que tiene precio para todos.
- Escanear un ticket con la cámara, elegir una foto o cargar un ticket de ejemplo.
- Corregir tienda, fecha, productos, cantidades, precios y descuento antes de guardar.
- Consultar los tickets guardados.
- Ver las tiendas en un mapa y elegir una como referencia si no quieres usar el GPS.

La tienda recomendada no es la más barata. Es la más cercana con información suficiente. Si ninguna cubre toda la lista, la app muestra la que más productos cubre y nombra los que faltan.

## Requisitos

- Xcode 26, con el simulador de iOS 26.5 que usa el proyecto `AppPrecios.xcodeproj`.
- Un iPhone para probar la cámara. En el simulador usa **Elegir foto** o **Usar ticket de ejemplo**.

Abre `AppPrecios.xcodeproj`, elige el esquema **AppPrecios** y corre en un simulador o en tu iPhone.

## Datos de prueba

La primera vez que abres la app, si todavía no hay tiendas, se carga `AppPrecios/Catalog/SeedCatalog.json`:

| Tienda | Papel en la demo | Desde Reforma |
| --- | --- | --- |
| Tienda Express | La más cercana, pero no tiene jitomate | Unas cuadras |
| Super Norte | La más cercana con los cuatro productos | Más lejos que Express |
| Abarrotes Sur | Más barata y con los cuatro productos | La más lejos |

El origen, si aún no hay GPS ni una tienda elegida, es un punto aproximado en Reforma, Ciudad de México. La lista inicial es leche entera 1 L, huevo 12 pz, tortilla de maíz 1 kg y jitomate 1 kg. Con una pieza de cada uno, Super Norte suma **$140.50** MXN. Abarrotes Sur suma **$117.00**, pero no se recomienda porque está más lejos.

Los precios de semilla tienen una fecha anterior a un ticket nuevo. Al guardar un escaneo, gana el precio más reciente de esa tienda.

## Cómo probar el flujo

1. Abre la pestaña **Lista**. Debes ver Super Norte, el total de $140.50 y una nota de que Abarrotes Sur es más barato pero está más lejos.
2. Abre **Escanear** y pulsa **Usar ticket de ejemplo**. El texto es de Super Norte, con leche a $30.00, pan de caja y un descuento de $5.00.
3. Revisa la pantalla, corrige lo que haga falta y pulsa **Guardar**.
4. En **Tickets** aparece ese recibo. En **Lista**, la leche queda en $30.00 y el total de los cuatro productos pasa a **$142.00**.
5. En **Tiendas** puedes ver el mapa. **Usar como referencia** fija el origen en esa tienda. **Volver a mi ubicación** regresa al GPS o, si no hay, al punto de Reforma.

Para repetir la demo desde cero en el simulador, borra la app. El catálogo solo se vuelve a crear si no hay tiendas.

La cámara pide permiso la primera vez que eliges **Escanear con cámara**. La ubicación se pide al abrir la app, salvo en las pruebas automáticas.

## Pruebas automáticas

En el esquema AppPrecios:

```bash
xcodebuild test -scheme AppPrecios -destination 'platform=iOS Simulator,name=iPhone 17'
```

Ajusta el nombre del simulador al que tengas instalado con iOS 26. Las pruebas de unidad cubren el parser, la regla de la tienda más cercana y la lectura de una foto generada. La prueba de UI recorre la lista, el ticket de ejemplo y el total actualizado. Lanza la app con `-reset-catalog` y `-skip-location` para no depender de un GPS ni de datos de una corrida anterior.

## Privacidad de este MVP

- La foto y el texto del ticket se quedan en el dispositivo.
- La app pide cámara, fotos y ubicación en uso. El texto está en la configuración del target.
- No hay analítica ni red propia.

## De este MVP a producción

1. **Cuentas.** Cada persona necesita una identidad para publicar observaciones y para no mezclar listas de desconocidos. La lista y los tickets completos siguen siendo privados.
2. **Base compartida.** Publicar solo la observación útil: producto normalizado, precio unitario, cantidad, tienda, coordenada de la tienda y fecha. Quitar nombre de cajero, últimos dígitos de tarjeta, folio, correo y cualquier otro dato personal antes de salir del teléfono. La foto no se sube. Postgres con consultas por tienda, producto y distancia encaja mejor que una base solo de documentos. SwiftData se queda como caché del teléfono. CloudKit sirve si el producto se limita a cuentas de Apple y se aceptan consultas más pobres.
3. **Calidad del dato.** Deduplicar productos, marcar precios viejos (por ejemplo, más de 14 días) y dejar de recomendar una tienda cuando la cobertura ya no es suficiente. Hace falta una forma de reportar un precio absurdo.
4. **Tiendas reales.** Confirmar la sucursal con el mapa en lugar de crear una tienda nueva por cada variante del nombre en el ticket.
5. **Pruebas de campo.** Tickets reales de varias cadenas, de noche y arrugados, en un dispositivo. La cámara del simulador no cuenta.
6. **TestFlight y App Store.** Política de privacidad, etiqueta de nutrición de privacidad, descripción de los permisos y los requisitos de `app-store-review` antes de enviar.

Las skills que corresponden a cada parte del código están en [AGENTS.md](AGENTS.md).
