#include <SoftwareSerial.h>
#include <Servo.h>

// =========================================================
// 1. CONFIGURACIÓN DE PINES Y VARIABLES (Arduino UNO)
// =========================================================

// --- Bluetooth (HC-05) ---
// TX del HC-05 al pin D10, RX del HC-05 al pin D11
SoftwareSerial BT(10, 11); 

// --- Sensor Ultrasónico ---
const int TRIG_PIN = 7;
const int ECHO_PIN = 8;

// --- Servo Motor (Radar) ---
const int SERVO_PIN = 12;
Servo radarServo;
int anguloRadar = 0;       
int direccionRadar = 10;   
unsigned long ultimoBarrido = 0;
const int intervaloBarrido = 60; // 60ms entre movimientos

// --- Motores L298N (Jumpers puestos en ENA y ENB) ---
// Motor Izquierdo
const int IN1 = 5; 
const int IN2 = 6; 
// Motor Derecho
const int IN3 = 9; 
const int IN4 = 3; 

// --- Configuración y Compensación ---
// AUMENTADO A 220 para compensar el robo de voltaje del L298N (rango 0-255)
int velocidad = 220; 
int offsetIzq = 0;   
int offsetDer = 0;   
bool modoAutonomo = false;
int distanciaActual = 150; 

// --- Variables para Máquina de Estados (Evasión) ---
int estadoEvasion = 0; // 0=Libre, 1=Retrocediendo, 2=Girando
unsigned long tiempoEvasion = 0;

// =========================================================
// 2. SETUP
// =========================================================
void setup() {
  Serial.begin(9600);
  BT.begin(9600);
  
  // Timeout corto para parseInt (evitar bloqueos de la app)
  BT.setTimeout(20); 
  
  // Pines Motrices
  pinMode(IN1, OUTPUT); pinMode(IN2, OUTPUT);
  pinMode(IN3, OUTPUT); pinMode(IN4, OUTPUT);
  
  // Pines Ultrasónico
  pinMode(TRIG_PIN, OUTPUT);
  pinMode(ECHO_PIN, INPUT);
  
  // Inicialización de Servo
  radarServo.attach(SERVO_PIN);
  radarServo.write(anguloRadar);
  
  detener(); 
  
  Serial.println("=====================================");
  Serial.println(" Amuyiri: UNO + L298N Inicializado ");
  Serial.println("=====================================");
}

// =========================================================
// 3. LOOP PRINCIPAL
// =========================================================
void loop() {
  procesarBluetooth();
  actualizarRadar();
  
  if (modoAutonomo) {
    rutinaAutonoma();
  }
}

// =========================================================
// 4. RUTINA AUTÓNOMA (No Bloqueante)
// =========================================================
void rutinaAutonoma() {
  if (estadoEvasion == 0) {
    bool obstaculoEnFrente = (anguloRadar > 60 && anguloRadar < 120 && distanciaActual < 25);
    
    if (obstaculoEnFrente) {
      estadoEvasion = 1; 
      tiempoEvasion = millis(); 
      detener();
      atras(); 
    } else {
      adelante();
    }
  } 
  else if (estadoEvasion == 1) {
    if (millis() - tiempoEvasion >= 400) {
      estadoEvasion = 2; 
      tiempoEvasion = millis();
      derecha(); 
    }
  } 
  else if (estadoEvasion == 2) {
    if (millis() - tiempoEvasion >= 400) {
      estadoEvasion = 0; 
      detener();
    }
  }
}

// =========================================================
// 5. BARRIDO DEL RADAR 
// =========================================================
void actualizarRadar() {
  if (millis() - ultimoBarrido >= intervaloBarrido) {
    ultimoBarrido = millis();

    anguloRadar += direccionRadar;
    if (anguloRadar >= 180) {
      anguloRadar = 180;
      direccionRadar = -10;
    } else if (anguloRadar <= 0) {
      anguloRadar = 0;
      direccionRadar = 10;
    }
    
    radarServo.write(anguloRadar);
    
    digitalWrite(TRIG_PIN, LOW);
    delayMicroseconds(2);
    digitalWrite(TRIG_PIN, HIGH);
    delayMicroseconds(10);
    digitalWrite(TRIG_PIN, LOW);
    
    long duracion = pulseIn(ECHO_PIN, HIGH, 10000); 
    
    if (duracion == 0) {
      distanciaActual = 150; 
    } else {
      distanciaActual = duracion / 58.2; 
    }
    
    // Trama de datos para la App: A:180,D:45
    BT.print("A:");
    BT.print(anguloRadar);
    BT.print(",D:");
    BT.println(distanciaActual);
  }
}

// =========================================================
// 6. PROCESAMIENTO BLUETOOTH
// =========================================================
void procesarBluetooth() {
  if (BT.available()) {
    char comando = BT.read();
    
    if (comando == 'V') {
      int v = BT.parseInt(); 
      if (v >= 0 && v <= 255) velocidad = v;
    }
    else if (comando == 'I') {
      offsetIzq = BT.parseInt();
    }
    else if (comando == 'D') {
      offsetDer = BT.parseInt();
    }
    else if (comando == 'A') {
      modoAutonomo = true;
      estadoEvasion = 0; 
      BT.println("ST:MODO AUTONOMO");
    }
    else if (comando == 'M') {
      modoAutonomo = false;
      detener();
      BT.println("ST:MODO MANUAL");
    }
    else if (!modoAutonomo && comando != '\n' && comando != '\r') {
      switch(comando) {
        case 'F': adelante(); break;
        case 'B': atras(); break;
        case 'L': izquierda(); break; 
        case 'R': derecha(); break;   
        case 'Q': curvaIzquierda(); break;
        case 'E': curvaDerecha(); break;
        case 'Z': curvaAtrasIzquierda(); break;
        case 'C': curvaAtrasDerecha(); break;
        case 'S': detener(); break;
      }
    }
  }
}

// =========================================================
// 7. CINEMÁTICA CON CONTROL DE VOLTAJE (PWM Directo a IN)
// =========================================================
void adelante() { 
  analogWrite(IN1, constrain(velocidad + offsetIzq, 0, 255)); analogWrite(IN2, 0); 
  analogWrite(IN3, constrain(velocidad + offsetDer, 0, 255)); analogWrite(IN4, 0); 
}
void atras() { 
  analogWrite(IN1, 0); analogWrite(IN2, constrain(velocidad + offsetIzq, 0, 255)); 
  analogWrite(IN3, 0); analogWrite(IN4, constrain(velocidad + offsetDer, 0, 255)); 
}
void izquierda() { 
  analogWrite(IN1, 0); analogWrite(IN2, constrain(velocidad + offsetIzq, 0, 255)); 
  analogWrite(IN3, constrain(velocidad + offsetDer, 0, 255)); analogWrite(IN4, 0); 
}
void derecha() { 
  analogWrite(IN1, constrain(velocidad + offsetIzq, 0, 255)); analogWrite(IN2, 0); 
  analogWrite(IN3, 0); analogWrite(IN4, constrain(velocidad + offsetDer, 0, 255)); 
}
void curvaIzquierda() { 
  analogWrite(IN1, constrain((velocidad / 2) + offsetIzq, 0, 255)); analogWrite(IN2, 0); 
  analogWrite(IN3, constrain(velocidad + offsetDer, 0, 255));      analogWrite(IN4, 0); 
}
void curvaDerecha() { 
  analogWrite(IN1, constrain(velocidad + offsetIzq, 0, 255));      analogWrite(IN2, 0); 
  analogWrite(IN3, constrain((velocidad / 2) + offsetDer, 0, 255)); analogWrite(IN4, 0); 
}
void curvaAtrasIzquierda() { 
  analogWrite(IN1, 0); analogWrite(IN2, constrain((velocidad / 2) + offsetIzq, 0, 255)); 
  analogWrite(IN3, 0); analogWrite(IN4, constrain(velocidad + offsetDer, 0, 255)); 
}
void curvaAtrasDerecha() { 
  analogWrite(IN1, 0); analogWrite(IN2, constrain(velocidad + offsetIzq, 0, 255)); 
  analogWrite(IN3, 0); analogWrite(IN4, constrain((velocidad / 2) + offsetDer, 0, 255)); 
}
void detener() { 
  analogWrite(IN1, 0); analogWrite(IN2, 0); 
  analogWrite(IN3, 0); analogWrite(IN4, 0); 
}