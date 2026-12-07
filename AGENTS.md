# Agentes en AppPrecios

AppPrecios es un MVP de iOS para escanear tickets de supermercado, guardar precios en el dispositivo y estimar una lista en la tienda más cercana que tenga datos suficientes. Este archivo dice qué skills leer, cuándo, cómo y por qué.

## Alcance que no se debe romper

- La base del MVP es SwiftData en el dispositivo. No agregues CloudKit, Firebase, Supabase ni cuentas de usuario en este alcance.
- Los montos son MXN. La interfaz de este MVP está en español.
- Una foto de ticket no sale del dispositivo. El usuario revisa tienda, fecha, líneas y descuento antes de guardar.
- La tienda recomendada es la más cercana con precio para todos los productos de la lista. Si ninguna cubre la lista, muestra la que más productos cubre y los que faltan.
- Los precios se comparan por el nombre normalizado del producto (minúsculas, sin acentos, espacios colapsados) y gana la observación más reciente de esa tienda.

## Dónde están las skills

Cada skill vive en `~/.claude/skills/<nombre>/SKILL.md`. Antes de editar la zona que le corresponde, lee ese archivo y sigue su flujo. El registro de instalación está en `~/skills-lock.json`. El origen es el repositorio `dpearson2699/swift-ios-skills`.

Si la carpeta de la skill no existe, instálala y vuelve a leer el `SKILL.md`:

```bash
npx skills add dpearson2699/swift-ios-skills --skill <nombre>
```

Para instalar el conjunto completo:

```bash
npx skills add dpearson2699/swift-ios-skills
```

No copies skills a `~/.cursor/skills-cursor/`. Esa ruta es interna de Cursor.

## Skills de este MVP

### swift-architecture

- Cuándo: al crear una feature, partir un tipo o decidir si hace falta otra capa.
- Cómo: MV. Las vistas expresan estado. Los servicios y los tipos puros (`ReceiptTextParser`, `BasketEstimator`, `CatalogSeeder`, `ReceiptSaver`) hacen el trabajo. No introduzcas ViewModel, TCA ni Clean Architecture para este tamaño.
- Por qué: el proyecto es un vertical slice y la skill pide el patrón más chico que deje el estado y las pruebas explícitos.

### swiftui-patterns

- Cuándo: al escribir o modificar vistas, `@State`, `@Environment` o previews.
- Cómo: `@Observable` aislado en `@MainActor` para `LocationProvider` y `EstimateOrigin`, inyectados con `.environment`. `@Query` para SwiftData. Previews con contenedor en memoria y catálogo sembrado.
- Por qué: separa el estado de la vista sin una capa extra.

### swiftui-navigation

- Cuándo: al cambiar pestañas, pushes o sheets.
- Cómo: `TabView` con `Tab` y un `NavigationStack` independiente por pestaña. El ticket en revisión se presenta con `.sheet(item:)`.
- Por qué: el template usaba `NavigationSplitView` para una lista de `Item` que ya no existe.

### swiftui-layout-components

- Cuándo: al armar listas, formularios, menús o estados vacíos.
- Cómo: `List`, `Form`, `DatePicker`, `Stepper` y `ContentUnavailableView`.
- Por qué: la revisión del ticket y la lista de compras son formularios, no layouts a mano.

### swiftui-liquid-glass

- Cuándo: al tocar la acción principal de guardar o la barra de pestañas.
- Cómo: la barra del `Tab` de iOS 26 ya adopta el material del sistema. El botón Guardar usa `.buttonStyle(.glassProminent)`. No pongas glass detrás de filas, precios ni mapas.
- Por qué: el destino del proyecto es iOS 26.5 y la skill reserva el glass para controles, no para el contenido.

### swiftdata

- Cuándo: al cambiar `Store`, `Product`, `PriceObservation`, `Receipt`, `ReceiptLine`, `ShoppingListItem`, el `ModelContainer` o la siembra.
- Cómo: clases `@Model`, relaciones con inverso y regla de borrado, `Decimal` para precios, foto del ticket con `@Attribute(.externalStorage)`. Siembra una sola vez si no hay tiendas. `-reset-catalog` borra y vuelve a sembrar.
- Por qué: es la persistencia local del MVP. No actives `cloudKitDatabase` aquí.

### swift-codable

- Cuándo: al editar `SeedCatalog.json` o `SeedCatalog`.
- Cómo: decodifica precios y cantidades desde strings con `Locale(identifier: "en_US_POSIX")` para no pasar por `Double`.
- Por qué: el JSON de prueba es el contrato de las tres tiendas, el punto de Reforma y la lista de cuatro productos.

### swift-formatstyle

- Cuándo: al mostrar o leer montos, fechas o distancias.
- Cómo: `Text(valor, format: .currency(code: "MXN"))`, fechas con `.dateTime` y distancias con `Measurement` + `.measurement`. En la UI no fuerces un locale. En el parser de tickets y en los valores de accesibilidad de prueba sí usa un contrato fijo (`es_MX` para la fecha del ticket, `en_US_POSIX` para el monto estable `140.50`).
- Por qué: el monto visible sigue al usuario y el ticket impreso tiene un formato propio.

### vision-framework

- Cuándo: al leer texto de una foto o de la cámara de documentos.
- Cómo: `RecognizeDocumentsRequest` y, si el texto no alcanza, `RecognizeTextRequest` con `.accurate`, `es-MX` y `en-US`. El resultado siempre pasa por el parser y por la pantalla de revisión.
- Por qué: el OCR es en el dispositivo y el destino es iOS 26, donde existe la API moderna.

### photokit

- Cuándo: al elegir una foto o pedir la cámara.
- Cómo: `PhotosPicker` para la biblioteca (funciona en el simulador y no pide permiso de fotos para explorar). `VNDocumentCameraViewController` para la cámara del dispositivo. Textos de uso en el target: cámara, fotos y ubicación.
- Por qué: el simulador no tiene cámara fiable; la foto y el ticket de ejemplo sí completan el flujo.

### swiftui-uikit-interop

- Cuándo: al modificar `DocumentScannerView`.
- Cómo: `UIViewControllerRepresentable`, delegate asignado en `makeUIViewController`, y `coordinator.parent = self` en `updateUIViewController`.
- Por qué: el escáner de documentos de VisionKit es UIKit.

### mapkit

- Cuándo: al mostrar tiendas, pedir ubicación o calcular distancia en la UI.
- Cómo: `Map`, `Marker` y `MapUserLocationButton`. `CLServiceSession` + `CLLocationUpdate.liveUpdates()` para una ubicación. Si el permiso se niega, la lista sigue usable con una tienda de referencia o el punto aproximado de Reforma. El permiso no se pide si el proceso arranca con `-skip-location`.
- Por qué: “la tienda más cercana” necesita un origen, y el mapa es la forma de elegirlo.

### swift-concurrency

- Cuándo: al mover OCR, ubicación o código entre actores.
- Cómo: el target aísla por defecto en `@MainActor` (`SWIFT_DEFAULT_ACTOR_ISOLATION`). El parser, el estimador, los puntos geográficos y el lector de Vision van `nonisolated` para poder probarlos y para que el `await` del OCR no se quede como trabajo de vista. No marques a mano un `ModelContext` como `Sendable`.
- Por qué: el proyecto ya compiló con Approachable Concurrency y visibilidad de miembros importados. Cada archivo debe importar el módulo cuyos miembros usa.

### swift-testing

- Cuándo: al agregar pruebas de parser, estimador, catálogo u OCR.
- Cómo: `@Test`, `#expect` y `#require` en el target `AppPreciosTests`. Deja los archivos XCTest que ya existían. Las pruebas de UI siguen en `AppPreciosUITests` con XCTest.
- Por qué: el target de unidad ya usa Swift Testing.

### ios-localization

- Cuándo: al agregar texto visible.
- Cómo: literales en español dentro de `Text`, `Button` y `String(localized:)`. Catálogo `AppPrecios/Localizable.xcstrings` con idioma fuente `es`. La región de desarrollo del proyecto es `es`.
- Por qué: Xcode extrae las cadenas y el producto de este MVP se usa en español.

### ios-accessibility

- Cuándo: al agregar controles, precios, el mapa o la foto del ticket.
- Cómo: controles del sistema con título. La foto lleva etiqueta. “Falta” y la frase de cobertura no dependen solo del color. El total de la lista expone un valor estable de dos decimales para la prueba de UI. Respeta el tipo dinámico con estilos de texto.
- Por qué: escanear, corregir y leer un total tienen que poder hacerse con VoiceOver.

### swift-api-design-guidelines

- Cuándo: al nombrar un tipo o una función nueva.
- Cómo: el parser `parse`, el estimador `estimate`, el normalizador `ProductName.normalized`. Los nombres de la UI van en español; los tipos de código, en inglés.
- Por qué: el sitio de llamada debe leerse como una frase.

### ios-simulator

- Cuándo: al correr la app o las pruebas en el simulador.
- Cómo: `xcodebuild test` con un simulador iOS 26. Las pruebas de UI lanzan con `-reset-catalog` y `-skip-location`. La cámara en vivo se comprueba en un dispositivo. En el simulador, “Elegir foto” y “Usar ticket de ejemplo” son el camino.
- Por qué: el simulador no sustituye la cámara ni el GPS de un iPhone.

## Skills de extracción del ticket

### apple-on-device-ai

- Cuándo: al leer un ticket escaneado, en `ReceiptIntelligence`.
- Cómo: Foundation Models con `@Generable` si `SystemLanguageModel.default.availability` es `.available` y `supportsLocale` acepta español o el locale del dispositivo. Los montos salen como texto y se convierten con el parser decimal. El texto del ticket y las tiendas conocidas van en el prompt. Si el modelo no está, rechaza la respuesta o no devuelve productos, se usa `ReceiptTextParser`. La revisión humana sigue siendo obligatoria antes de guardar.
- Por qué: no hay API de pago ni modelo descargado. El modelo del sistema propone tienda, líneas, descuento, total e IVA; no se le pide que calcule.

### natural-language

- Cuándo: justo antes de armar el prompt del modelo.
- Cómo: `NLLanguageRecognizer` con límite a español e inglés, una instancia por lectura, sin compartirla entre tareas.
- Por qué: el modelo necesita saber el idioma del ticket. Este framework no extrae precios.

## Skills que no se usan en el código del MVP

- **cloudkit** y **authentication**: sincronizar entre personas es un paso de producción, descrito en el README. No las actives en este esquema.
- **coreml**: no hay un modelo entrenado de tickets. No conviertas ni empaquetes uno para este corte.
- **swiftui-animation**, **swiftui-performance**, **swiftlint**: no forman parte de este corte. Úsalas solo si una interacción concreta o un cuelgue lo piden.

## Delegación con Local Agent Hub (LAH)

AppPrecios puede ejecutarse como repo registrado en LAH (MCP `user-lah` o `python -m lah.cli`).

- **Cuándo**: cambios acotados (p. ej. una vista) con `allowed_paths` estrechos y criterios de aceptación claros. Las instrucciones deben ser **quirúrgicas** (qué no borrar: Stepper, helpers, etc.).
- **Cómo**: el planificador (Cursor) escribe la tarea; LAH prepara worktree, inyecta contexto (AGENTS + Context7), elige `qwen2.5-coder:14b` para un solo `.swift`, valida truncación/build/tests. Revisa el diff del worktree antes de integrar.
- **Cuándo no**: secretos, push/merge, refactors amplios, o cambios que un modelo local ya truncó o rompió el archivo — corrige a mano o con el agente de Cursor.
- Las mismas reglas de este `AGENTS.md` aplican a los ejecutores locales: MV, español en UI, sin CloudKit en este alcance.
- Skill de delegación: lee `lah-delegate` (personal `~/.cursor/skills/lah-delegate` o la copia en el repo LAH `.cursor/skills/lah-delegate`).
