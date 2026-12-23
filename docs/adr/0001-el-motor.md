# ADR-0001 · El motor

Fecha: 2026-12-23 · Estado: aceptada

## Contexto

Manejar las páginas web de varios chats de IA a la vez es el mismo trabajo para cualquier app que quiera hacerlo. Conviene resolverlo una sola vez, sin atarlo a una app ni a una interfaz.

## Decisión

1. Si cualquier app lo necesitaría igual, va al motor; si solo una lo usa, va a esa app.
2. El motor no conoce ninguna interfaz. Recibe la ventana por raw-window-handle, y su trabajo avanza desde el bucle de la app: con el ejecutor de su interfaz o con una llamada a `Tasks::tick` por cuadro.
3. El motor exige el «Sí» de una persona. `prepare_send` dice dónde se enviaría, y solo `PendingSend::confirmed_by_person` envía, una vez. Soltarlo no envía nada.
4. Un mensaje va a un chat vacío (`Chat::New`) o al chat en curso (`Chat::Ongoing`). En curso, no se envía si el chat cambió desde que se pegó.
5. El motor devuelve errores con código y datos; cada app escribe sus textos.
6. Al cerrar el último panel y llamar a `shutdown`, no queda nada vivo: ni ventanas, ni ganchos, ni hilos. Así puede vivir en una DLL que se descarga.
7. Windows usa wry y WebView2. Android usará WebView directamente, porque wry no crea ventanas hijas ahí. Lo que no toca una página compila en todas las plataformas.
8. Lo demostrado con Verus va en un crate aparte, que compila con cargo normal.

## Consecuencias

- El motor no ve quién pulsó: una app que contestara «Sí» sola rompería la regla sin que el motor lo note. Cada app debería llevar una prueba que lo vigile.
- Una app por turnos confirma cada turno; un «Sí» cubre a todos los destinos de ese turno.
- Un cambio en el motor puede pedir una versión nueva antes de usarlo en una app.
- Una tarea que entra en pánico dentro de `Tasks::tick` se lleva a las demás: una app que siga después de un pánico las vuelve a crear.

## Qué la revisaría

Que una app necesite algo que obligue al motor a conocerla, o que el motor necesite saber qué interfaz lo usa.
