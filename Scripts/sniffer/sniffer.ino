#include <SPI.h>
#include <mcp_can.h>

const int SPI_CS_PIN = 10;
MCP_CAN CAN(SPI_CS_PIN);

void setup() {
  // Velocidade altíssima para não perder nenhum pacote
  Serial.begin(115200); 
  while (!Serial);

  // Inicia o módulo CAN (Modo Normal para ler o carro real)
  if (CAN_OK == CAN.begin(MCP_ANY, CAN_500KBPS, MCP_8MHZ)) {
    CAN.setMode(MCP_NORMAL); 
  } else {
    Serial.println("Erro ao iniciar o modulo CAN!");
    while(1); 
  }
}

void loop() {
  long unsigned int rxId;
  unsigned char len = 0;
  unsigned char rxBuf[8];

  // Se chegou mensagem da BSI do carro...
  if (CAN_MSGAVAIL == CAN.checkReceive()) {
    CAN.readMsgBuf(&rxId, &len, rxBuf);

    // ==========================================
    // TRADUTOR PARA O SAVVYCAN / APP DE CELULAR
    // ==========================================
    // Formata o ID
    if ((rxId & 0x80000000) == 0x80000000) {
      Serial.print("T"); 
      char idStr[9]; 
      sprintf(idStr, "%08lX", (rxId & 0x1FFFFFFF)); 
      Serial.print(idStr);
    } else {
      Serial.print("t"); 
      char idStr[4]; 
      sprintf(idStr, "%03lX", (rxId & 0x7FF)); 
      Serial.print(idStr);
    }
    
    // Imprime o tamanho da mensagem (ex: 8 bytes)
    Serial.print(len);
    
    // Imprime cada um dos bytes em formato Hexadecimal (ex: 1A 2B 3C...)
    for (int i = 0; i < len; i++) {
      char dataStr[3]; 
      sprintf(dataStr, "%02X", rxBuf[i]); 
      Serial.print(dataStr);
    }
    
    // ======== A MÁGICA DO TIMESTAMP ========
    unsigned int timestamp = millis() % 60000;
    char timeStr[5];
    // CORREÇÃO: Vírgula adicionada no sprintf
    sprintf(timeStr, "%04X", timestamp);
    Serial.print(timeStr);
    
    // O 'Enter' final que avisa o SavvyCAN que a mensagem acabou
    Serial.print('\r'); 
  }
}