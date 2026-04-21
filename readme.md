## a

## 1. Requerimientos Funcionales (RF)

Estos definen las tareas específicas que la aplicación debe ejecutar.

### A. Gestión de Comunicación

- **RF01 - Conexión Bluetooth:** La app debe permitir escanear, listar y conectarse a dispositivos Bluetooth Classic (HC-05).
- **RF02 - Terminal de Datos:** La app debe tener una consola para visualizar los datos "crudos" (Strings) que llegan desde el Arduino para depuración.

### B. Control del Robot

- **RF03 - Control Manual (Joystick):** Interfaz táctil para enviar comandos de movimiento (`F`, `B`, `L`, `R`, `S`) en tiempo real.
- **RF04 - Cambio de Modo:** Un selector (Switch/Toggle) para alternar entre **Modo Manual** y **Modo Autónomo**.
- **RF05 - Parada de Emergencia:** Botón de alta prioridad visible en todo momento para detener los motores instantáneamente.

### C. Telemetría y Visualización

- **RF06 - Radar Sonar:** Representación gráfica en un semicírculo que muestre la posición del servo y la distancia detectada por el ultrasónico.
- **RF07 - Indicador de Distancia:** Visualización numérica prominente de la distancia al objeto más cercano (en cm).
- **RF08 - Alertas de Proximidad:** Notificaciones visuales (cambio de color a rojo) cuando un objeto esté a menos de 10 cm.

### D. Requerimientos Avanzados (Opcionales/Mapeo)

- **RF09 - Registro de Mapa:** Capacidad de persistir los puntos detectados en una cuadrícula (`Grid`) para formar un plano de la zona.
- **RF10 - Exportación de Datos:** Opción para guardar el log de navegación o el mapa generado en un archivo JSON o CSV.

---

## 2. Requerimientos No Funcionales (RNF)

Estos definen los atributos de calidad del sistema.

- **RNF01 - Latencia:** El tiempo de respuesta desde que se presiona un botón hasta que el robot reacciona no debe superar los **100ms**.
- **RNF02 - Usabilidad:** La interfaz debe ser intuitiva, con iconos claros para el control y alto contraste para uso en exteriores o laboratorios.
- **RNF03 - Estabilidad de Conexión:** La app debe detectar automáticamente si el Bluetooth se desconecta y notificar al usuario.
- **RNF04 - Portabilidad:** Al estar hecha en **Flutter**, la app debe ser capaz de ejecutarse en Android (mínimo versión 8.0) con el mismo código base.
- **RNF05 - Eficiencia Energética:** La app no debe drenar excesivamente la batería del celular mientras mantiene la conexión activa.

---

## 3. Arquitectura de Datos (El "Contrato" Arduino-App)

Para que todo esto funcione, necesitamos definir un protocolo de comunicación claro. Como informático, esto se llama **API Design**:

| Comando/Dato   | Formato Serial                    | Descripción                            |
| :------------- | :-------------------------------- | :------------------------------------- |
| **Movimiento** | `'F'`, `'B'`, `'L'`, `'R'`, `'S'` | Comandos de una sola letra.            |
| **Modos**      | `'A'` (Autónomo), `'M'` (Manual)  | Cambia la lógica del código.           |
| **Radar**      | `"A:180,D:45\n"`                  | El Arduino envía Ángulo y Distancia.   |
| **Estado**     | `"ST:OBSTACULO"`                  | El Arduino informa eventos detectados. |

---

## 4. Tecnologías a Utilizar

1.  **Framework:** Flutter (Lenguaje Dart).
2.  **Paquete de Comunicación:** `flutter_bluetooth_serial`.
3.  **Gráficos del Radar:** `CustomPainter` de Flutter (para dibujo vectorial de alto rendimiento).
4.  **Estado de la App:** `Provider` o `Bloc` para que el radar se actualice fluidamente sin reconstruir toda la pantalla.
