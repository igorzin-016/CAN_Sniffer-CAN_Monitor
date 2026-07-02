import processing.serial.*;

Serial portaArduino;
String dadosRecebidos = "";

// Variáveis Mapeadas
int rpm = 0, vel = 0, tps = 0, combustivel = 0; 
int tempAguaPainel = 0, tempMotorReal = 0, tempCambio = 0, tempAdmissao = 0;
String marcha = "P", statusFreio = "LIVRE", statusFreioMao = "SOLTO", statusFarol = "DESLIGADO";
boolean portaMot = false, portaPass = false, portaTE = false, portaTD = false;
boolean alertaCintoMot = false, alertaCintoPass = false;
boolean setaEsq = false, setaDir = false;
boolean modoSport = false; 

// Variáveis Fantasmas
float bateria = 12.5;    
int tempExterna = 22;    
boolean modoEco = false; 
boolean portaMalas = false;
boolean arCondicionado = false;
String limpador = "DESLIGADO";

// ==========================================
// VARIÁVEIS DO COMPUTADOR DE BORDO E PERFORMANCE
// ==========================================
float distanciaMetros = 0;
int tempoParadoMs = 0, tempoAndandoMs = 0;
float velAnterior = 0, aceleracaoG = 0;
int ultimoCalculo = 0;

// Cronômetros de Performance
int tempo0_40 = 0, tempo0_60 = 0, tempo0_80 = 0;
boolean medindoArrancada = false;
int inicioArrancadaMs = 0;

// Térmica e Condução
int maxTempMotor = 0, maxTempCambio = 0;
float scoreConducao = 100.0;
String perfilConducao = "NORMAL";

PrintWriter arquivoLog;
int abaAtual = 0; 
final int TOTAL_ABAS = 5; // Aumentamos para 5 telas!

void setup() {
  size(1024, 600); 
  smooth(); 
  
  String nomeArquivo = "Log_I-Cockpit_" + year() + "-" + month() + "-" + day() + "_" + hour() + "h" + minute() + "m.csv";
  arquivoLog = createWriter(nomeArquivo);
  arquivoLog.println("Tempo,RPM,Vel,TempPainel,TempReal,TempCambio,TempAdmissao,Pedal,Combustivel,Marcha,Freio,FreioMao,Farol,SetaEsq,SetaDir,Sport");
  
  ultimoCalculo = millis();
  
  try {
    String nomePorta = Serial.list()[0]; 
    portaArduino = new Serial(this, nomePorta, 115200);
    portaArduino.bufferUntil('\n'); 
    println("I-Cockpit Online na porta: " + nomePorta);
  } catch (Exception e) {
    println("Aguardando conexao Serial...");
  }
}

void draw() {
  background(10, 15, 20); 
  
  calcularTelemetria(); // Roda a matemática invisível em tempo real
  desenharCabecalho();
  
  switch(abaAtual) {
    case 0: desenharAbaDrive(); break;
    case 1: desenharAbaDiagnostico(); break;
    case 2: desenharAbaCarroceria(); break;
    case 3: desenharAbaConforto(); break;
    case 4: desenharAbaPerformance(); break; // Nova aba de Telemetria!
  }
}

void keyPressed() {
  if (keyCode == RIGHT) { abaAtual++; if (abaAtual >= TOTAL_ABAS) abaAtual = 0; } 
  else if (keyCode == LEFT) { abaAtual--; if (abaAtual < 0) abaAtual = TOTAL_ABAS - 1; }
  else if (key == 'q' || key == 'Q') { arquivoLog.flush(); arquivoLog.close(); exit(); }
}

// ==========================================
// CÁLCULOS MATEMÁTICOS DE TELEMETRIA (BACKGROUND)
// ==========================================
void calcularTelemetria() {
  int agora = millis();
  int dt = agora - ultimoCalculo;
  
  if (dt > 0 && dt < 1000) { 
    // 1. Distância Percorrida (Integração)
    float velMs = vel / 3.6;
    distanciaMetros += velMs * (dt / 1000.0);
    
    // 8. Tempo Parado vs Andando
    if (vel > 0) tempoAndandoMs += dt;
    else tempoParadoMs += dt;
    
    // 2. Aceleração em Força G
    float velAnteriorMs = velAnterior / 3.6;
    float aceleracaoMs2 = (velMs - velAnteriorMs) / (dt / 1000.0);
    aceleracaoG = aceleracaoMs2 / 9.81;
    
    // 9. Esforço Térmico (Picos)
    if (tempMotorReal > maxTempMotor) maxTempMotor = tempMotorReal;
    if (tempCambio > maxTempCambio) maxTempCambio = tempCambio;
    
    // 7. Estilo de Condução (Score de 0 a 100)
    if (aceleracaoG > 0.25 || aceleracaoG < -0.3) scoreConducao -= 0.15; // Trancos
    if (tps > 70) scoreConducao -= 0.1; // Pé pesado
    if (scoreConducao < 0) scoreConducao = 0;
    if (scoreConducao < 100 && aceleracaoG > -0.1 && aceleracaoG < 0.1 && tps < 30) scoreConducao += 0.05; // Regenera andando suave
    
    if (scoreConducao > 80) perfilConducao = "ECO / SUAVE";
    else if (scoreConducao > 50) perfilConducao = "DINÂMICO";
    else perfilConducao = "AGRESSIVO";
    
    // 3. Máquina de Estados: Cronômetros 0-X km/h
    if (vel == 0) {
      medindoArrancada = true;
      inicioArrancadaMs = agora;
      tempo0_40 = 0; tempo0_60 = 0; tempo0_80 = 0;
    } else if (medindoArrancada) {
      int decorrido = agora - inicioArrancadaMs;
      if (vel >= 40 && tempo0_40 == 0) tempo0_40 = decorrido;
      if (vel >= 60 && tempo0_60 == 0) tempo0_60 = decorrido;
      if (vel >= 80 && tempo0_80 == 0) { tempo0_80 = decorrido; medindoArrancada = false; }
    }
  }
  
  velAnterior = vel;
  ultimoCalculo = agora;
}

// ==========================================
// DESENHOS DE INTERFACE
// ==========================================
void desenharCabecalho() {
  for (int i = 0; i < 15; i++) {
    int limiteLuz = 2500 + (i * 233); 
    if (rpm > limiteLuz) {
      if (i < 8) fill(0, 255, 50); else if (i < 12) fill(255, 200, 0); else fill(255, 0, 0);              
    } else fill(30); 
    noStroke(); rect(62 + (i * 60), 20, 50, 15, 5); 
  }
  textAlign(CENTER, CENTER); textSize(18);
  String titulo = "";
  if (abaAtual == 0) titulo = "◀  1. MODO DRIVE (RACING)  ▶";
  else if (abaAtual == 1) titulo = "◀  2. DIAGNÓSTICO TÉRMICO  ▶";
  else if (abaAtual == 2) titulo = "◀  3. CARROCERIA (BODY & LIGHTS)  ▶";
  else if (abaAtual == 3) titulo = "◀  4. CONFORTO E CABINE  ▶";
  else if (abaAtual == 4) titulo = "◀  5. COMPUTADOR DE BORDO E PERFORMANCE  ▶";
  fill(0, 255, 200); text(titulo, width/2, 60);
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

void desenharAbaDiagnostico() {
  int y = 150;
  fill(30); rect(80, y, 250, 300, 15);
  fill(150); textSize(24); text("MOTOR", 205, y+40);
  if (tempMotorReal > 115) fill(255, 50, 50); else fill(0, 200, 255); 
  textSize(70); text(tempMotorReal + "°", 205, y+110);
  fill(100); textSize(16); text("PAINEL: " + tempAguaPainel + "°", 205, y+160);
  fill(150); textSize(18); text("ADMISSÃO (IAT)", 205, y+220);
  fill(255, 200, 0); textSize(40); text(tempAdmissao + "°", 205, y+260);

  fill(30); rect(380, y, 250, 300, 15);
  fill(150); textSize(24); text("CÂMBIO (ATF)", 505, y+40);
  if (tempCambio > 105) fill(255, 50, 50); else fill(255, 150, 0); 
  textSize(80); text(tempCambio + "°", 505, y+150);
  
  fill(30); rect(680, y, 250, 300, 15);
  fill(150); textSize(24); text("SISTEMA", 805, y+40);
  if (modoEco) { fill(0, 255, 0); rect(700, y+80, 210, 50, 10); fill(0); textSize(24); text("MODO ECO", 805, y+100); }
  else { fill(50); rect(700, y+80, 210, 50, 10); fill(150); textSize(20); text("ECO OFF", 805, y+100); }
  if (modoSport) { fill(255, 0, 0); rect(700, y+150, 210, 50, 10); fill(255); textSize(24); text("MODO SPORT", 805, y+170); }
  else { fill(50); rect(700, y+150, 210, 50, 10); fill(150); textSize(20); text("SPORT OFF", 805, y+170); }
}

void desenharAbaCarroceria() {
  if (setaEsq) fill(255, 150, 0); else fill(50); ellipse(350, 150, 60, 60);
  if (setaDir) fill(255, 150, 0); else fill(50); ellipse(670, 150, 60, 60);
  fill(40); stroke(100); strokeWeight(4); rect(420, 200, 180, 350, 30); noStroke();
  desenharPorta(380, 250, portaMot); desenharPorta(600, 250, portaPass); 
  desenharPorta(380, 360, portaTE);  desenharPorta(600, 360, portaTD);   
  if (portaMalas) fill(255, 0, 0); else fill(0, 150, 0); rect(450, 560, 120, 20, 5);
  
  fill(30); rect(50, 150, 250, 350, 15);
  fill(150); textSize(20); text("LUZES EXTERNAS", 175, 180);
  fill(255); textSize(30); text(statusFarol, 175, 230);
  fill(150); textSize(20); text("FREIO (PÉ)", 175, 330);
  if(statusFreio.equals("PISADO")) fill(255, 0, 0); else fill(255); text(statusFreio, 175, 370);
  fill(150); textSize(20); text("FREIO (MÃO)", 175, 430);
  if(statusFreioMao.equals("PUXADO")) fill(255, 0, 0); else fill(255); text(statusFreioMao, 175, 470);
}

void desenharAbaConforto() {
  int y = 150;
  fill(30); rect(80, y, 250, 300, 15);
  fill(150); textSize(24); text("COMBUSTÍVEL", 205, y+40);
  fill(50); rect(130, y+80, 150, 40, 10);
  if (combustivel <= 15) fill(255, 0, 0); else fill(255, 150, 0); 
  float largTanque = map(combustivel, 0, 100, 0, 150); rect(130, y+80, largTanque, 40, 10);
  fill(255); textSize(50); text(combustivel + "%", 205, y+180);

  fill(30); rect(380, y, 250, 300, 15);
  fill(150); textSize(24); text("CLIMATIZAÇÃO", 505, y+40);
  if (arCondicionado) { fill(0, 150, 255); rect(400, y+80, 210, 60, 10); fill(255); textSize(24); text("A/C LIGADO", 505, y+110); }
  else { fill(50); rect(400, y+80, 210, 60, 10); fill(150); textSize(20); text("A/C OFF", 505, y+110); }
  fill(100); textSize(20); text("TEMP. EXTERNA", 505, y+190);
  fill(255); textSize(50); text(tempExterna + "°", 505, y+240);

  fill(30); rect(680, y, 250, 300, 15);
  fill(150); textSize(24); text("CABINE", 805, y+40);
  if(alertaCintoMot || alertaCintoPass) fill(255,0,0); else fill(0,150,0);
  rect(700, y+80, 210, 60, 10); fill(255); textSize(20); 
  if(alertaCintoMot || alertaCintoPass) text("CINTO SOLTO!", 805, y+110); else text("CINTOS OK", 805, y+110);
}

// ==========================================
// ABA 5: O COMPUTADOR DE BORDO E TELEMETRIA AVANÇADA
// ==========================================
void desenharAbaPerformance() {
  int cy = 130;
  
  // QUADRANTE 1: DISTÂNCIA E TEMPO
  fill(30); rect(40, cy, 450, 200, 15);
  fill(0, 255, 200); textAlign(LEFT, TOP); textSize(22); text("📍 VIAGEM ATUAL", 60, cy+20);
  fill(255); textSize(45); text(nf(distanciaMetros / 1000.0, 0, 2) + " km", 60, cy+60);
  fill(150); textSize(18); 
  text("Andando: " + nf(tempoAndandoMs/60000, 2) + "m " + nf((tempoAndandoMs/1000)%60, 2) + "s", 60, cy+130);
  text("Parado (Trânsito): " + nf(tempoParadoMs/60000, 2) + "m " + nf((tempoParadoMs/1000)%60, 2) + "s", 60, cy+160);

  // QUADRANTE 2: PERFORMANCE DINÂMICA
  fill(30); rect(530, cy, 450, 200, 15);
  fill(255, 100, 0); textSize(22); text("⏱️ TESTES DE ARRANQUE", 550, cy+20);
  fill(255); textSize(24);
  text("0 - 40 km/h: "  + (tempo0_40 > 0 ? nf(tempo0_40/1000.0, 0, 1) + " s" : "--"), 550, cy+70);
  text("0 - 60 km/h: "  + (tempo0_60 > 0 ? nf(tempo0_60/1000.0, 0, 1) + " s" : "--"), 550, cy+110);
  text("0 - 80 km/h: "  + (tempo0_80 > 0 ? nf(tempo0_80/1000.0, 0, 1) + " s" : "--"), 550, cy+150);
  if(medindoArrancada && vel > 0) { fill(255,0,0); textSize(16); text("GRAVANDO...", 800, cy+25); }

  // QUADRANTE 3: ESFORÇO TÉRMICO E EFICIÊNCIA
  fill(30); rect(40, cy+220, 450, 200, 15);
  fill(255, 50, 50); textSize(22); text("🔥 SAÚDE TÉRMICA (PICOS)", 60, cy+240);
  fill(255); textSize(20);
  text("Pico Motor Real: " + maxTempMotor + "°", 60, cy+290);
  text("Pico Câmbio ATF: " + maxTempCambio + "°", 60, cy+330);
  fill(150); textSize(16); 
  text("Eficiência (Delta Motor-Painel): " + abs(tempMotorReal - tempAguaPainel) + "° de diferença", 60, cy+370);

  // QUADRANTE 4: CONDUÇÃO E MAPA DE ESFORÇO
  fill(30); rect(530, cy+220, 450, 200, 15);
  fill(0, 150, 255); textSize(22); text("🏎️ ANÁLISE DE CONDUÇÃO", 550, cy+240);
  
  // Força G
  fill(255); textSize(24); text("Força G: " + nf(aceleracaoG, 0, 2) + " G", 550, cy+290);
  
  // Score do Motorista
  if (scoreConducao > 80) fill(0,255,0); else if (scoreConducao > 50) fill(255,200,0); else fill(255,0,0);
  text("Score: " + nf(scoreConducao, 0, 0) + "/100 (" + perfilConducao + ")", 550, cy+330);
  
  // Relação RPM x Vel (Mapa de Carga Simples)
  fill(150); textSize(16);
  float relacao = (vel > 0) ? (float)rpm / vel : 0;
  text("Mapa de Carga Atual: " + nf(relacao, 0, 1) + " RPM por km/h", 550, cy+370);
  
  textAlign(CENTER, CENTER); // Volta para a formatação padrão das outras abas
}

void desenharPorta(int x, int y, boolean aberta) {
  if (aberta) fill(255, 0, 0); else fill(0, 150, 0); rect(x, y, 40, 80, 5);
}

void serialEvent(Serial porta) {
  dadosRecebidos = porta.readStringUntil('\n');
  if (dadosRecebidos != null) {
    dadosRecebidos = trim(dadosRecebidos); 
    if (dadosRecebidos.contains(",")) {
      String[] partes = split(dadosRecebidos, ',');
      for (int i = 0; i < partes.length; i++) {
        String pedaco = partes[i];
        
        if (pedaco.startsWith("R:")) rpm = int(pedaco.substring(2)); 
        else if (pedaco.startsWith("V:")) vel = int(pedaco.substring(2));
        else if (pedaco.startsWith("T:")) tempAguaPainel = int(pedaco.substring(2));
        else if (pedaco.startsWith("t:")) tempMotorReal = int(pedaco.substring(2)); 
        else if (pedaco.startsWith("O:")) tempCambio = int(pedaco.substring(2)); 
        else if (pedaco.startsWith("I:")) tempAdmissao = int(pedaco.substring(2));
        else if (pedaco.startsWith("A:")) tps = int(pedaco.substring(2));
        else if (pedaco.startsWith("C:")) combustivel = int(pedaco.substring(2)); 
        else if (pedaco.startsWith("M:")) marcha = pedaco.substring(2);
        else if (pedaco.startsWith("F:")) statusFreio = pedaco.substring(2); 
        else if (pedaco.startsWith("H:")) statusFreioMao = pedaco.substring(2); 
        else if (pedaco.startsWith("L:")) statusFarol = pedaco.substring(2);
        else if (pedaco.startsWith("K:")) modoSport = (pedaco.charAt(2) == '1'); 
        else if (pedaco.startsWith("E:")) modoEco = (pedaco.charAt(2) == '1');
        else if (pedaco.startsWith("P:")) {
          portaMot = (pedaco.charAt(2) == '1'); portaPass = (pedaco.charAt(3) == '1');
          portaTE = (pedaco.charAt(4) == '1'); portaTD = (pedaco.charAt(5) == '1');
        }
        else if (pedaco.startsWith("S:")) {
          alertaCintoMot = (pedaco.charAt(2) == '1'); alertaCintoPass = (pedaco.charAt(3) == '1');
        }
        else if (pedaco.startsWith("B:")) {
          setaEsq = (pedaco.charAt(2) == '1'); setaDir = (pedaco.charAt(3) == '1');
        }
      }
      arquivoLog.println(millis() + "," + rpm + "," + vel + "," + tempAguaPainel + "," + tempMotorReal + "," + tempCambio + "," + tempAdmissao + "," + tps + "," + combustivel + "," + marcha + "," + statusFreio + "," + statusFreioMao + "," + statusFarol + "," + setaEsq + "," + setaDir + "," + modoSport);
      arquivoLog.flush(); 
    }
  }
}