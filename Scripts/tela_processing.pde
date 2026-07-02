import processing.serial.*;

Serial portaArduino;
String dadosRecebidos = "";

int rpm = 0, vel = 0, tempAgua = 0, tps = 0, combustivel = 0; 
String marcha = "P", statusFreio = "LIVRE", statusFreioMao = "SOLTO", statusFarol = "DESLIGADO";

// Variáveis de Segurança
boolean portaMot = false, portaPass = false, portaTE = false, portaTD = false;
boolean alertaCintoMot = false, alertaCintoPass = false;

int abaAtual = 0; 
final int TOTAL_ABAS = 2;

void setup() {
  size(1024, 600); 
  smooth(); 
  try {
    String nomePorta = Serial.list()[0]; 
    portaArduino = new Serial(this, nomePorta, 115200);
    portaArduino.bufferUntil('\n'); 
  } catch (Exception e) {
    println("Erro na Porta Serial!");
  }
}

void draw() {
  background(10, 15, 20); 
  desenharCabecalho();
  if (abaAtual == 0) desenharAbaDrive(); else desenharAbaTelemetria();
}

void keyPressed() {
  if (keyCode == RIGHT) { abaAtual++; if (abaAtual >= TOTAL_ABAS) abaAtual = 0; } 
  else if (keyCode == LEFT) { abaAtual--; if (abaAtual < 0) abaAtual = TOTAL_ABAS - 1; }
}

void desenharCabecalho() {
  for (int i = 0; i < 15; i++) {
    int limiteLuz = i * (6000 / 15); 
    if (rpm > limiteLuz) {
      if (i < 8) fill(0, 255, 50); else if (i < 12) fill(255, 200, 0); else fill(255, 0, 0);              
    } else fill(30); 
    noStroke(); rect(62 + (i * 60), 20, 50, 15, 5); 
  }
  textAlign(CENTER, CENTER); textSize(16);
  if (abaAtual == 0) { fill(0, 255, 200); text("◀  I-COCKPIT : MODO DRIVE  ▶", width/2, 60); } 
  else { fill(255, 100, 0); text("◀  DIAGNÓSTICO DA CARROCERIA  ▶", width/2, 60); }
}

void desenharAbaDrive() {
  fill(255); textAlign(CENTER, CENTER); textSize(180); text(vel, width/2, 280);
  fill(100); textSize(30); text("km/h", width/2, 390);

  stroke(0, 255, 200); strokeWeight(3); fill(20, 25, 30);
  rect(width/2 + 200, 150, 120, 140, 20); 
  noStroke(); fill(0, 255, 200); textSize(90); text(marcha, width/2 + 260, 210);
  
  fill(50); rect(150, 150, 40, 300, 10); 
  float alturaRpm = map(rpm, 0, 6500, 0, 300); if (alturaRpm > 300) alturaRpm = 300; 
  if (rpm < 4000) fill(0, 255, 150); else fill(255, 50, 0);
  rect(150, 450 - alturaRpm, 40, alturaRpm, 10); 
  fill(255); textSize(40); text(rpm, 170, 480); fill(100); textSize(18); text("RPM", 170, 510);
  
  fill(50); rect(830, 150, 40, 300, 10); 
  float alturaTps = map(tps, 0, 100, 0, 300); if (alturaTps > 300) alturaTps = 300;
  if (tps < 50) fill(0, 200, 255); else if (tps < 85) fill(255, 200, 0); else fill(255, 0, 0);
  rect(830, 450 - alturaTps, 40, alturaTps, 10); 
  fill(255); textSize(40); text(tps + "%", 850, 480); fill(100); textSize(18); text("PEDAL", 850, 510);
}

void desenharAbaTelemetria() {
  // LINHA 1 (Y = 110, Altura = 180) - Mecânica
  int y1 = 110;
  
  fill(30, 35, 40); rect(20, y1, 184, 180, 15);
  fill(150); textSize(18); textAlign(CENTER, CENTER); text("MOTOR", 112, y1+30);
  if (tempAgua > 95) fill(255, 50, 50); else fill(0, 200, 255); textSize(60); text(tempAgua + "°", 112, y1+110);

  fill(30, 35, 40); rect(220, y1, 184, 180, 15);
  fill(150); textSize(18); text("FREIO PÉ", 312, y1+30);
  if (statusFreio.equals("PISADO")) { fill(255, 0, 0); rect(230, y1+70, 164, 80, 10); fill(255); textSize(24); text("PISADO", 312, y1+110); } 
  else { fill(0, 100, 0); rect(230, y1+70, 164, 80, 10); fill(150); textSize(24); text("LIVRE", 312, y1+110); }

  fill(30, 35, 40); rect(420, y1, 184, 180, 15);
  fill(150); textSize(18); text("ALAVANCA", 512, y1+30);
  if (statusFreioMao.equals("PUXADO")) { fill(255, 0, 0); rect(430, y1+70, 164, 80, 10); fill(255); textSize(24); text("PUXADO", 512, y1+110); } 
  else { fill(0, 100, 0); rect(430, y1+70, 164, 80, 10); fill(150); textSize(24); text("SOLTO", 512, y1+110); }

  fill(30, 35, 40); rect(620, y1, 184, 180, 15);
  fill(150); textSize(18); text("ILUMINAÇÃO", 712, y1+30);
  if (statusFarol.equals("ALTO")) { fill(0, 100, 255); rect(630, y1+70, 164, 80, 10); fill(255); textSize(24); text("ALTO", 712, y1+110); } 
  else if (statusFarol.equals("BAIXO")) { fill(0, 200, 0); rect(630, y1+70, 164, 80, 10); fill(255); textSize(24); text("BAIXO", 712, y1+110); } 
  else if (statusFarol.equals("LANTERNA")) { fill(150, 200, 0); rect(630, y1+70, 164, 80, 10); fill(255); textSize(22); text("LANTERNA", 712, y1+110); } 
  else { fill(50); rect(630, y1+70, 164, 80, 10); fill(150); textSize(22); text("DESLIG.", 712, y1+110); }

  fill(30, 35, 40); rect(820, y1, 184, 180, 15);
  fill(150); textSize(18); text("TANQUE", 912, y1+30); fill(50); rect(830, y1+70, 164, 40, 10);
  if (combustivel <= 15) fill(255, 0, 0); else fill(255, 150, 0); float largTanque = map(combustivel, 0, 100, 0, 164); rect(830, y1+70, largTanque, 40, 10);
  fill(255); textSize(26); text(combustivel + "%", 912, y1+140);

  // ==========================================
  // LINHA 2 (Y = 320, Altura = 250) - Segurança (O seu Hack!)
  // ==========================================
  int y2 = 320;
  
  // CAIXA DE PORTAS LATERAIS
  fill(30, 35, 40); rect(20, y2, 480, 250, 15);
  fill(150); textSize(22); text("STATUS DAS PORTAS", 260, y2+40);
  
  // Desenha 4 botões dinâmicos de porta
  desenharBotaoPorta("MOTORISTA", portaMot, 50, y2+80);
  desenharBotaoPorta("PASSAGEIRO", portaPass, 270, y2+80);
  desenharBotaoPorta("TRAS. ESQ.", portaTE, 50, y2+160);
  desenharBotaoPorta("TRAS. DIR.", portaTD, 270, y2+160);

  // CAIXA DE CINTOS DE SEGURANÇA
  fill(30, 35, 40); rect(524, y2, 480, 250, 15);
  fill(150); textSize(22); text("CINTOS DE SEGURANÇA", 764, y2+40);
  
  // Desenha os status do cinto
  desenharBotaoCinto("MOTORISTA", alertaCintoMot, 560, y2+100);
  desenharBotaoCinto("PASSAGEIRO", alertaCintoPass, 790, y2+100);
}

// Função auxiliar para desenhar a caixinha de cada porta
void desenharBotaoPorta(String nome, boolean aberta, int x, int y) {
  if (aberta) fill(255, 0, 0); else fill(0, 100, 0); // Vermelho = Aberta
  rect(x, y, 200, 60, 10);
  if (aberta) fill(255); else fill(150);
  textSize(20); text(nome, x + 100, y + 28);
}

// Função auxiliar para desenhar o status de cada cinto
void desenharBotaoCinto(String nome, boolean solto, int x, int y) {
  if (solto) fill(255, 100, 0); else fill(0, 150, 255); // Laranja = Alerta, Azul = Ok
  rect(x, y, 200, 100, 10);
  fill(255); textSize(20); text(nome, x + 100, y + 35);
  textSize(26); 
  if (solto) { fill(255, 0, 0); text("SOLTO!", x + 100, y + 70); } 
  else { fill(0, 255, 0); text("OK", x + 100, y + 70); }
}

void serialEvent(Serial porta) {
  dadosRecebidos = porta.readStringUntil('\n');
  if (dadosRecebidos != null) {
    dadosRecebidos = trim(dadosRecebidos); 
    String[] partes = split(dadosRecebidos, ',');
    
    for (int i = 0; i < partes.length; i++) {
      String pedaco = partes[i];
      if (pedaco.startsWith("R:")) rpm = int(pedaco.substring(2)); 
      else if (pedaco.startsWith("V:")) vel = int(pedaco.substring(2));
      else if (pedaco.startsWith("T:")) tempAgua = int(pedaco.substring(2));
      else if (pedaco.startsWith("M:")) marcha = pedaco.substring(2);
      else if (pedaco.startsWith("F:")) statusFreio = pedaco.substring(2); 
      else if (pedaco.startsWith("H:")) statusFreioMao = pedaco.substring(2); 
      else if (pedaco.startsWith("A:")) tps = int(pedaco.substring(2));
      else if (pedaco.startsWith("L:")) statusFarol = pedaco.substring(2);
      else if (pedaco.startsWith("C:")) combustivel = int(pedaco.substring(2)); 
      
      // DECODIFICANDO AS PORTAS (P:1000)
      else if (pedaco.startsWith("P:")) {
        portaMot = (pedaco.charAt(2) == '1');
        portaPass = (pedaco.charAt(3) == '1');
        portaTE = (pedaco.charAt(4) == '1');
        portaTD = (pedaco.charAt(5) == '1');
      }
      // DECODIFICANDO OS CINTOS (S:10)
      else if (pedaco.startsWith("S:")) {
        alertaCintoMot = (pedaco.charAt(2) == '1');
        alertaCintoPass = (pedaco.charAt(3) == '1');
      }
    }
  }
}
