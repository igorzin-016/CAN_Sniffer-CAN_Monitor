#include <SPI.h>
#include <mcp_can.h>

const int SPI_CS_PIN = 10;
MCP_CAN CAN(SPI_CS_PIN);

// Variáveis de Telemetria
int rpm = 0, vel = 0, tps = 0, tempAgua = 0, tempCambio = 0, combustivel = 0; 
String marchaAtual = "P", statusFreio = "SOLTO", statusFreioMao = "SOLTO", statusFarol = "DESLIGADO"; 

// Variáveis de Segurança, Carroçaria e Dinâmica
bool portaMot = false, portaPass = false, portaTrasEsq = false, portaTrasDir = false;
bool alertaCintoMot = false, alertaCintoPass = false;
bool setaEsq = false, setaDir = false;
bool modoSport = false; // A NOVA DESCOBERTA!
bool modoEco = false;

unsigned long tempoUltimoEnvio = 0;

void setup() {
  Serial.begin(115200); 
  while (!Serial);

  if (CAN_OK == CAN.begin(MCP_ANY, CAN_500KBPS, MCP_8MHZ)) {
    CAN.setMode(MCP_NORMAL); 
  }
}

void lerRedeCAN() {
  long unsigned int rxId;
  unsigned char len = 0;
  unsigned char rxBuf[8];

  if (CAN_MSGAVAIL == CAN.checkReceive()) {
    CAN.readMsgBuf(&rxId, &len, rxBuf);

    // RPM E ACELERADOR (0x208)
    if (rxId == 0x208) {
      rpm = ((rxBuf[0] * 256) + rxBuf[1]) / 8;
      tps = map(rxBuf[3], 0, 254, 0, 100); 
      if(tps < 0) tps = 0; if(tps > 100) tps = 100;
    }

    // VELOCIDADE (0x30D)
    if (rxId == 0x30D) {
      vel = ((rxBuf[0] * 256) + rxBuf[1]) / 100;
    }

    // TEMPERATURA DA ÁGUA (0x488)
    if (rxId == 0x488) {
      tempAgua = rxBuf[5]; 
    }

    //temp cambio
    if (rxId == 0x489) {
      byte marcha = rxBuf[0]; 
      byte atf = rxBuf[3];

      if (marcha != 0xF2 && marcha != 0xF3 && atf >= 40 && atf <= 130) {
        tempCambio = atf; // D4, sem -40
      }
    }

    
    // MARCHA E MODO SPORT (0x489)
    if (rxId == 0x0489){
      // Decodificação da Marcha
      if      (rxBuf[0] == 0x00) marchaAtual = "P";
      else if (rxBuf[0] == 0x91) marchaAtual = "R";
      else if (rxBuf[0] == 0xA2) marchaAtual = "N";
      else if (rxBuf[0] == 0x13) marchaAtual = "D1";
      else if (rxBuf[0] == 0x23) marchaAtual = "D2";
      else if (rxBuf[0] == 0x33) marchaAtual = "D3";
      else if (rxBuf[0] == 0x43) marchaAtual = "D4";
      else if (rxBuf[0] == 0x53) marchaAtual = "D5";
      else if (rxBuf[0] == 0x63) marchaAtual = "D6";

      // Decodificação do SPORT (Byte 1, Bit 2)
      modoSport = (rxBuf[1]) == 04; //  | (rxBuf[3]) == 14;

      modoEco = (rxBuf[1]) == 0x0C; 
    }

    // COMBUSTÍVEL (0x552) - Mantido para observação
    if (rxId == 0x552) {
      combustivel = rxBuf[6]; 
    }

    // PORTAS - FLAG MESTRE (0x072)
    if (rxId == 0x072) {
      if (rxBuf[0] == 0x00) {
        // Algo abriu! Acende todas as portas na tela como alerta geral por enquanto
        portaMot = true; portaPass = true; portaTrasEsq = true; portaTrasDir = true;
      } else if (rxBuf[0] == 0x02) {
        // Tudo fechado! Apaga tudo.
        portaMot = false; portaPass = false; portaTrasEsq = false; portaTrasDir = false;
      }
    }

    // FREIOS (0x412) - Lógica de portas removida daqui!
    if (rxId == 0x0412){
      if (rxBuf[0] == 0x30 || rxBuf[0] == 0x38) statusFreio = "PISADO"; else statusFreio = "LIVRE";
      if (rxBuf[0] == 0x18 || rxBuf[0] == 0x38) statusFreioMao = "PUXADO"; else statusFreioMao = "SOLTO";
    }

    // ILUMINAÇÃO (0x50D) - Escala Contínua Ajustada
    if (rxId == 0x050D) {
      if (rxBuf[5] >= 0x69) statusFarol = "LANTERNA";
      else if (rxBuf[5] >= 0x66) statusFarol = "BAIXO"; // O 0x67 cai perfeitamente aqui!
      else if (rxBuf[5] >= 0x64) statusFarol = "ALTO";
      else statusFarol = "DESLIGADO"; 
    }

    // CINTOS DE SEGURANÇA (0x572)
    if (rxId == 0x0572) {
      alertaCintoMot  = (rxBuf[0] & 0x40); 
      alertaCintoPass = (rxBuf[0] & 0x10); 
    }

    // SETAS (0x452)
    if (rxId == 0x0452) {
      setaEsq = (rxBuf[0] & 0x20);
      setaDir = (rxBuf[0] & 0x10);
    }
  }
}

void loop() {
  lerRedeCAN();   

  if (millis() - tempoUltimoEnvio > 100) { 
    tempoUltimoEnvio = millis();
    
    Serial.print("R:"); Serial.print(rpm); Serial.print(",");
    Serial.print("V:"); Serial.print(vel); Serial.print(",");
    Serial.print("T:"); Serial.print(tempAgua); Serial.print(",");
    Serial.print("O:"); Serial.print(tempCambio); Serial.print(",");
    Serial.print("A:"); Serial.print(tps); Serial.print(",");
    Serial.print("C:"); Serial.print(combustivel); Serial.print(","); 
    Serial.print("M:"); Serial.print(marchaAtual); Serial.print(",");
    Serial.print("F:"); Serial.print(statusFreio); Serial.print(","); 
    Serial.print("H:"); Serial.print(statusFreioMao); Serial.print(","); 
    Serial.print("L:"); Serial.print(statusFarol); Serial.print(","); 
    
    // Mandando o status do SPORT!
    Serial.print("K:"); Serial.print(modoSport ? "1" : "0"); Serial.print(",");
    Serial.print("E:"); Serial.print(modoEco ? "1" : "0"); Serial.print(","); 
    
    Serial.print("P:");
    Serial.print(portaMot ? "1" : "0");
    Serial.print(portaPass ? "1" : "0");
    Serial.print(portaTrasEsq ? "1" : "0");
    Serial.print(portaTrasDir ? "1" : "0");
    Serial.print(",");
    
    Serial.print("S:");
    Serial.print(alertaCintoMot ? "1" : "0"); 
    Serial.print(alertaCintoPass ? "1" : "0");
    Serial.print(",");

    Serial.print("B:");
    Serial.print(setaEsq ? "1" : "0");
    Serial.println(setaDir ? "1" : "0");
  }
}