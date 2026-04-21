#include <SoftwareSerial.h>

// --- Configuración de Comunicación ---
// HC-05: TX al pin D10, RX al pin D11
SoftwareSerial BT(10, 11); 

// --- Pines de los Motores (Driver DRV8833) ---
// Motor Izquierdo
const int IN1 = 5; 
const int IN2 = 6; 
// Motor Derecho
const int IN3 = 9; 
const int IN4 = 3; 

// --- Variables Globales Dinámicas ---
int velocidad = 150; // Velocidad de crucero base (0 - 255)
int offsetIzq = 0;   // Compensación fuerza motor izquierdo (Ej: -20 o +15)
int offsetDer = 0;   // Compensación fuerza motor derecho (Ej: -20 o +15)

void setup() {
  Serial.begin(9600);
  BT.begin(9600);
  
  // Anti-Congelamiento: Límite de espera de 50ms para parsear números
  BT.setTimeout(50); 
  
  // Configuración de pines de potencia
  pinMode(IN1, OUTPUT); pinMode(IN2, OUTPUT);
  pinMode(IN3, OUTPUT); pinMode(IN4, OUTPUT);
  
  detener();
  
  Serial.println("=====================================");
  Serial.println("  Nayra: Sistema Motriz en Linea   ");
  Serial.println("=====================================");
  Serial.println("Listo para recibir protocolo de control.");
}

void loop() {
  if (BT.available()) {
    char comando = BT.read();
    
    // ---------------------------------------------------------
    // 1. AJUSTES Y CALIBRACIÓN (Velocidad y Offsets)
    // ---------------------------------------------------------
    if (comando == 'V') {
      int nuevaVel = BT.parseInt(); 
      if (nuevaVel >= 0 && nuevaVel <= 255) {
        velocidad = nuevaVel;
        Serial.print(">> Velocidad Base: "); Serial.println(velocidad);
      }
    }
    else if (comando == 'I') {
      offsetIzq = BT.parseInt();
      Serial.print(">> Offset Izquierdo: "); Serial.println(offsetIzq);
    }
    else if (comando == 'D') {
      offsetDer = BT.parseInt();
      Serial.print(">> Offset Derecho: "); Serial.println(offsetDer);
    }
    
    // ---------------------------------------------------------
    // 2. CONTROL DE MOVIMIENTO (8 Vías)
    // ---------------------------------------------------------
    else {
      if(comando != '\n' && comando != '\r') {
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
}

// =========================================================
// CINEMÁTICA: FUNCIONES DE DIRECCIÓN CON COMPENSACIÓN
// =========================================================

void adelante() { 
  int velIzq = constrain(velocidad + offsetIzq, 0, 255);
  int velDer = constrain(velocidad + offsetDer, 0, 255);
  
  analogWrite(IN1, velIzq); analogWrite(IN2, 0); 
  analogWrite(IN3, velDer); analogWrite(IN4, 0); 
}

void atras() { 
  int velIzq = constrain(velocidad + offsetIzq, 0, 255);
  int velDer = constrain(velocidad + offsetDer, 0, 255);
  
  analogWrite(IN1, 0); analogWrite(IN2, velIzq); 
  analogWrite(IN3, 0); analogWrite(IN4, velDer); 
}

void izquierda() { 
  int velIzq = constrain(velocidad + offsetIzq, 0, 255);
  int velDer = constrain(velocidad + offsetDer, 0, 255);
  
  analogWrite(IN1, 0); analogWrite(IN2, velIzq); 
  analogWrite(IN3, velDer); analogWrite(IN4, 0); 
}

void derecha() { 
  int velIzq = constrain(velocidad + offsetIzq, 0, 255);
  int velDer = constrain(velocidad + offsetDer, 0, 255);
  
  analogWrite(IN1, velIzq); analogWrite(IN2, 0); 
  analogWrite(IN3, 0); analogWrite(IN4, velDer); 
}

// --- Curvas suaves hacia adelante ---
void curvaIzquierda() { 
  // Rueda izquierda gira más lento para curvar
  int velIzqLenta = constrain((velocidad / 2) + offsetIzq, 0, 255);
  int velDer = constrain(velocidad + offsetDer, 0, 255);
  
  analogWrite(IN1, velIzqLenta); analogWrite(IN2, 0); 
  analogWrite(IN3, velDer);      analogWrite(IN4, 0); 
}

void curvaDerecha() { 
  // Rueda derecha gira más lento para curvar
  int velIzq = constrain(velocidad + offsetIzq, 0, 255);
  int velDerLenta = constrain((velocidad / 2) + offsetDer, 0, 255);
  
  analogWrite(IN1, velIzq);      analogWrite(IN2, 0); 
  analogWrite(IN3, velDerLenta); analogWrite(IN4, 0); 
}

// --- Curvas suaves en reversa ---
void curvaAtrasIzquierda() { 
  int velIzqLenta = constrain((velocidad / 2) + offsetIzq, 0, 255);
  int velDer = constrain(velocidad + offsetDer, 0, 255);
  
  analogWrite(IN1, 0); analogWrite(IN2, velIzqLenta); 
  analogWrite(IN3, 0); analogWrite(IN4, velDer); 
}

void curvaAtrasDerecha() { 
  int velIzq = constrain(velocidad + offsetIzq, 0, 255);
  int velDerLenta = constrain((velocidad / 2) + offsetDer, 0, 255);
  
  analogWrite(IN1, 0); analogWrite(IN2, velIzq); 
  analogWrite(IN3, 0); analogWrite(IN4, velDerLenta); 
}

// --- Freno Total ---
void detener() { 
  analogWrite(IN1, 0); analogWrite(IN2, 0); 
  analogWrite(IN3, 0); analogWrite(IN4, 0); 
}