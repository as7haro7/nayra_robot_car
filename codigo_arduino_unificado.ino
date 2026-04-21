#include <SoftwareSerial.h>
#include <Servo.h>

// =========================================================
// 1. CONFIGURACIÓN DE PINES Y VARIABLES
// =========================================================

SoftwareSerial BT(10, 11); 

const int TRIG_PIN = 7;
const int ECHO_PIN = 8;

const int SERVO_PIN = 12;
Servo radarServo;
int anguloRadar = 0;       
int direccionRadar = 10;   
unsigned long ultimoBarrido = 0;
const int intervaloBarrido = 60; 

// Motores 
const int IN1 = 5; const int IN2 = 6; 
const int IN3 = 9; const int IN4 = 3; 

int velocidad = 150; 
int offsetIzq = 0;   
int offsetDer = 0;   
bool modoAutonomo = false;
int distanciaActual = 150; 

// --- VARIABLES PARA MÁQUINA DE ESTADOS (EVASIÓN) ---
int estadoEvasion = 0; // 0=Libre, 1=Retrocediendo, 2=Girando
unsigned long tiempoEvasion = 0;

// =========================================================
// 2. SETUP
// =========================================================
void setup() {
  Serial.begin(9600);
  BT.begin(9600);
  BT.setTimeout(20); 
  
  pinMode(IN1, OUTPUT); pinMode(IN2, OUTPUT);
  pinMode(IN3, OUTPUT); pinMode(IN4, OUTPUT);
  pinMode(TRIG_PIN, OUTPUT); pinMode(ECHO_PIN, INPUT);
  
  radarServo.attach(SERVO_PIN);
  radarServo.write(anguloRadar);
  
  detener(); 
  Serial.println("Nayra: Sistema Motriz y Radar Optimizados");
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
// 4. RUTINA AUTÓNOMA (Máquina de Estados No Bloqueante)
// =========================================================
void rutinaAutonoma() {
  // ESTADO 0: Camino Libre
  if (estadoEvasion == 0) {
    bool obstaculoEnFrente = (anguloRadar > 60 && anguloRadar < 120 && distanciaActual < 25);
    
    if (obstaculoEnFrente) {
      estadoEvasion = 1; // Cambia de estado
      tiempoEvasion = millis(); // Guarda el momento exacto
      detener();
      atras(); // Inicia el movimiento hacia atrás
    } else {
      adelante();
    }
  } 
  // ESTADO 1: Retrocediendo
  else if (estadoEvasion == 1) {
    // Si ya pasaron 400ms desde que empezó a retroceder...
    if (millis() - tiempoEvasion >= 400) {
      estadoEvasion = 2; // Cambia de estado
      tiempoEvasion = millis();
      derecha(); // Inicia el giro
    }
  } 
  // ESTADO 2: Girando
  else if (estadoEvasion == 2) {
    // Si ya pasaron 400ms desde que empezó a girar...
    if (millis() - tiempoEvasion >= 400) {
      estadoEvasion = 0; // Termina la maniobra, vuelve a estado libre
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
    
    // Optimización de Memoria (Sin clase String)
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
      estadoEvasion = 0; // Reiniciar estado al entrar a modo autónomo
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
// 7. CINEMÁTICA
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