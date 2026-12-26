// ============================================================================
// HEAT BALANCE TEST ON FOUR-STROKE DIESEL ENGINE (3D APDE)
// Pure Processing for Android (APDE) - P3D - Zero External Libraries Required
// Copy & paste this entire file into a new APDE sketch and tap Run.
// ============================================================================

// ---------------- CONSTANTS ----------------
final float S_DIESEL   = 0.835f;    // Specific gravity of diesel (gm/cc)
final float CV_DIESEL  = 44000.0f;  // Calorific value of diesel (kJ/kg)
final float CP_WATER   = 4.187f;    // Specific heat of water (kJ/kg.K)
final float CP_GAS     = 1.005f;    // Specific heat of exhaust gas (kJ/kg.K)
final float CD_ORIFICE = 0.64f;     // Coefficient of discharge of orifice
final float RHO_WATER  = 1000.0f;   // Density of water (kg/m^3)
final float RHO_NTP    = 1.293f;    // Density of air at NTP (kg/m^3)
final float GRAVITY    = 9.81f;     // Acceleration due to gravity (m/s^2)
final float FUEL_VOL   = 10.0f;     // Burette fuel measurement volume x (cc)

// ---------------- MEASURED / SAMPLE READINGS (EDITABLE LIVE) ----------------
float valN      = 1500.0f;  // Engine speed (rpm)
float valW1     = 2.0f;     // Spring balance reading (kg)
float valW2     = 10.0f;    // Dead weight on loading device (kg)
float val_t     = 50.0f;    // Time for 10cc fuel consumption (sec)
float val_h1    = 7.5f;     // Manometer limb 1 (cm)
float val_h2    = 2.5f;     // Manometer limb 2 (cm)
float val_ta    = 30.0f;    // Ambient / room temperature (deg C)
float val_tw1   = 30.0f;    // Cooling water inlet temp (deg C)
float val_tw2   = 45.0f;    // Cooling water outlet temp (deg C)
float val_tg    = 260.0f;   // Exhaust gas temperature (deg C)
float val_nRev  = 2.0f;     // Flow meter revolutions
float val_mRev  = 1.0f;     // Mass of water per revolution (kg)
float val_Tflow = 60.0f;    // Time for n revolutions (sec)
float valD_mm   = 300.0f;   // Brake drum diameter (mm)
float val_d_mm  = 20.0f;    // Rope / belt thickness (mm)
float val_do_mm = 20.0f;    // Orifice diameter (mm)

// ---------------- COMPUTED HEAT BALANCE VALUES ----------------
float valWnet, valRe, val_h_m, valTFC, valBP;
float valQs, valQBP, valPctBP;
float valMw, valQcw, valPctCW;
float valRhoRTP, valH_air, valAreaO, valVa, valMa, valMf, valMg, valQg, valPctG;
float valQua, valPctUA;

// ---------------- ANIMATION & INTERACTION STATE ----------------
boolean running    = true;
boolean labelsOn   = true;
boolean valve1Open = true;  // Close to run live 10cc burette stopwatch test
int panelMode      = 0;     // 0=LIVE, 1=CALC, 2=TABLE, 3=READINGS, 4=HIDE

float crankAngle = 0.0f;    // 0 to 4*PI (full 720-deg 4-stroke cycle)
float animPhase  = 0.0f;    // Continuous timer for particles & water ripples
int lastMillis   = 0;

// Live burette timer state
float buretteFill    = 1.0f;  // 1.0 = full (0 cc used), 0.0 = 10 cc consumed
float buretteElapsed = 0.0f;
boolean testComplete = false;

// 3D Orbit camera controls (touch-drag + buttons)
float rotX = -0.24f;
float rotY = -0.14f;
float zoom = 0.0f;
boolean dragging3D = false;
float lastTX = 0.0f, lastTY = 0.0f;

// Colors
int colBg, colPlate, colSteel, colDarkMetal, colBrass, colCopper;
int colColdWater, colHotWater, colDiesel, colAir, colRope;
int colUIbg, colAccent, colText, colBP, colCW, colGas, colUA;

// Projected 3D labels
final int MAX_LABELS = 22;
String[] lblTxt = new String[MAX_LABELS];
float[]  lblX   = new float[MAX_LABELS];
float[]  lblY   = new float[MAX_LABELS];
int[]    lblCol = new int[MAX_LABELS];
int lblCount = 0;

// Touch buttons
final int MAX_BTNS = 9;
Btn[] btns = new Btn[MAX_BTNS];
int btnCount = 0;

int lastW = 0, lastH = 0;

// 4-Stroke phase labels
String[] strokeNames = { "SUCTION", "COMPRESSION", "POWER (INJ)", "EXHAUST" };
int curStroke = 0;

// ============================================================================
// APDE / PROCESSING LIFECYCLE
// ============================================================================
void settings() {
  fullScreen(P3D);
}

void setup() {
  orientation(LANDSCAPE);

  // Color palette
  colBg        = color(15, 22, 32);
  colPlate     = color(44, 53, 64);
  colSteel     = color(158, 170, 184);
  colDarkMetal = color(64, 72, 84);
  colBrass     = color(214, 172, 76);
  colCopper    = color(184, 110, 68);
  colColdWater = color(38, 155, 240);
  colHotWater  = color(242, 92, 62);
  colDiesel    = color(238, 178, 42);
  colAir       = color(135, 225, 255);
  colRope      = color(214, 184, 118);

  colUIbg      = color(10, 16, 26, 214);
  colAccent    = color(68, 198, 255);
  colText      = color(240, 246, 252);

  colBP        = color(54, 214, 146);   // Green  - Useful work
  colCW        = color(56, 164, 250);   // Blue   - Cooling water
  colGas       = color(255, 134, 62);   // Orange - Exhaust gas
  colUA        = color(190, 128, 245);  // Purple - Unaccounted loss

  for (int i = 0; i < MAX_BTNS; i++) {
    btns[i] = new Btn();
  }

  recalculatePhysics();
  lastMillis = millis();
  lastW = width;
  lastH = height;
  layoutButtons();
}

void draw() {
  // Handle Android orientation/resize cleanly
  if (width != lastW || height != lastH) {
    lastW = width;
    lastH = height;
    layoutButtons();
  }

  int now = millis();
  float dt = (now - lastMillis) / 1000.0f;
  lastMillis = now;
  dt = constrain(dt, 0.0f, 0.08f);

  if (running) {
    // Visual crankshaft speed scaled smoothly so strokes stay readable
    float radPerSec = map(valN, 1200.0f, 1600.0f, 4.4f, 6.2f);
    crankAngle += radPerSec * dt;
    if (crankAngle >= TWO_PI * 2.0f) {
      crankAngle -= TWO_PI * 2.0f;
    }
    animPhase += dt;

    // Live 10cc Burette Stopwatch when Fuel Valve 1 is closed
    if (!valve1Open && !testComplete) {
      buretteElapsed += dt;
      buretteFill = 1.0f - (buretteElapsed / max(0.01f, val_t));
      if (buretteFill <= 0.0f) {
        buretteFill = 0.0f;
        buretteElapsed = val_t;
        testComplete = true;
      }
    } else if (valve1Open && buretteFill < 1.0f) {
      buretteFill = min(1.0f, buretteFill + dt * 0.45f);
      if (buretteFill >= 1.0f) {
        buretteElapsed = 0.0f;
        testComplete = false;
      }
    }
  }

  // Determine active stroke (0..3)
  float deg = degrees(crankAngle) % 720.0f;
  if (deg < 180.0f)      curStroke = 0;
  else if (deg < 360.0f) curStroke = 1;
  else if (deg < 540.0f) curStroke = 2;
  else                   curStroke = 3;

  background(colBg);

  // ==================== 3D SCENE PASS ====================
  hint(ENABLE_DEPTH_TEST);
  setupLights();

  float sceneScale = min(width / 960.0f, height / 520.0f) * 0.96f;
  float centerShiftX = (panelMode == 4) ? width * 0.50f : width * 0.36f;

  lblCount = 0;
  pushMatrix();
  translate(centerShiftX, height * 0.51f, zoom * sceneScale);
  scale(sceneScale);
  rotateX(rotX);
  rotateY(rotY);

  drawBaseplate();
  drawWaterSystem();
  drawFuelSystem();
  drawAirSystem();
  drawDieselEngine();         // 4-Stroke Engine BEHIND Brake Drum
  drawExhaustSystem();
  drawBrakeDynamometer();     // Brake Drum in FRONT of Engine

  popMatrix();

  // ==================== 2D HUD OVERLAY PASS ====================
  hint(DISABLE_DEPTH_TEST);
  noLights();

  if (labelsOn) {
    drawProjectedLabels();
  }
  drawTopTitle();
  drawSidePanel();
  drawBottomToolbar();

  hint(ENABLE_DEPTH_TEST);
}

// ============================================================================
// HEAT BALANCE CALCULATIONS
// ============================================================================
void applyLoadPreset(float newW2) {
  valW2 = constrain(newW2, 2.0f, 18.0f);
  float f = valW2 / 10.0f; // f = 1.0 corresponds to default sample readings

  valW1     = 0.2f * valW2;
  valN      = 1540.0f - 4.0f * valW2;
  val_t     = 50.0f / (0.45f + 0.55f * f);
  val_tw1   = 30.0f;
  val_ta    = 30.0f;
  val_tw2   = 30.0f + 15.0f * (0.45f + 0.55f * f);
  val_tg    = 155.0f + 105.0f * (0.45f + 0.55f * f);

  float hCm = 4.2f + 0.8f * f;
  val_h1    = 5.0f + hCm * 0.5f;
  val_h2    = 5.0f - hCm * 0.5f;

  val_nRev  = 2.0f;
  val_mRev  = 1.0f;
  val_Tflow = 60.0f;

  // Reset burette stopwatch cleanly
  buretteFill = 1.0f;
  buretteElapsed = 0.0f;
  testComplete = false;
  valve1Open = true;

  recalculatePhysics();
}

void recalculatePhysics() {
  valWnet   = max(0.0f, valW2 - valW1);
  float Dm  = valD_mm / 1000.0f;
  float dm  = val_d_mm / 1000.0f;
  float doM = val_do_mm / 1000.0f;
  val_h_m   = abs(val_h1 - val_h2) / 100.0f;

  float safeT     = max(0.01f, val_t);
  float safeTflow = max(0.01f, val_Tflow);
  float safeTaK   = max(1.0f, 273.0f + val_ta);

  // 1. Total Fuel Consumption (kg/hr)
  valTFC = (FUEL_VOL / safeT) * S_DIESEL * (3600.0f / 1000.0f);

  // 2. Effective radius (m) & Brake Power (kW)
  valRe = (Dm + dm) / 2.0f;
  valBP = (2.0f * PI * valN * valWnet * valRe * GRAVITY) / 60000.0f;

  // 3. Heat supplied by fuel (kJ/hr)
  valQs = valTFC * CV_DIESEL;

  // 4. Heat equivalent of useful work / Brake Power (kJ/hr)
  valQBP   = 3600.0f * valBP;
  valPctBP = (valQs > 0.0f) ? (valQBP / valQs) * 100.0f : 0.0f;

  // 5. Heat carried away by cooling water (kJ/hr)
  valMw    = (val_nRev * val_mRev * 3600.0f) / safeTflow;
  valQcw   = valMw * CP_WATER * (val_tw2 - val_tw1);
  valPctCW = (valQs > 0.0f) ? (valQcw / valQs) * 100.0f : 0.0f;

  // 6. Heat lost through exhaust gases (kJ/hr)
  valRhoRTP = (RHO_NTP * 273.0f) / safeTaK;
  valH_air  = val_h_m * (RHO_WATER / valRhoRTP);
  valAreaO  = (PI * doM * doM) / 4.0f;
  valVa     = CD_ORIFICE * valAreaO * sqrt(2.0f * GRAVITY * valH_air);
  valMa     = valVa * 3600.0f * valRhoRTP;
  valMf     = valTFC;
  valMg     = valMa + valMf;
  valQg     = valMg * CP_GAS * (val_tg - val_ta);
  valPctG   = (valQs > 0.0f) ? (valQg / valQs) * 100.0f : 0.0f;

  // 7. Unaccounted heat loss (kJ/hr)
  valQua   = valQs - (valQBP + valQcw + valQg);
  valPctUA = (valQs > 0.0f) ? (valQua / valQs) * 100.0f : 0.0f;
}

// ============================================================================
// LIGHTING & BASEPLATE
// ============================================================================
void setupLights() {
  ambientLight(95, 104, 118);
  directionalLight(220, 228, 240, -0.45f, 0.72f, -0.55f);
  directionalLight(105, 130, 165, 0.65f, 0.25f, 0.50f);
  pointLight(180, 200, 225, 0, -240, 260);
}

void drawBaseplate() {
  pushMatrix();
  pushStyle();
  translate(0, 204, 0);
  fill(colPlate);
  stroke(70, 82, 96);
  strokeWeight(1.2f);
  box(840, 18, 360);

  // Grid markings on top surface
  stroke(62, 74, 88, 130);
  strokeWeight(1.0f);
  for (int gx = -400; gx <= 400; gx += 40) {
    line(gx, -9.5f, -170, gx, -9.5f, 170);
  }
  for (int gz = -170; gz <= 170; gz += 40) {
    line(-410, -9.5f, gz, 410, -9.5f, gz);
  }
  popStyle();
  popMatrix();
}

// ============================================================================
// 1. COOLING WATER SYSTEM
// ============================================================================
void drawWaterSystem() {
  // --- Main Water Tank (bottom-left front) ---
  pushMatrix();
  pushStyle();
  translate(-335, 145, 72);
  fill(colDarkMetal);
  noStroke();
  pushMatrix();
  translate(0, 46, 0);
  box(114, 8, 94);
  popMatrix();

  fill(28, 138, 225, 175);
  noStroke();
  pushMatrix();
  translate(0, 10, 0);
  box(102, 72, 82);
  popMatrix();

  float wave = sin(animPhase * 3.0f) * 1.4f;
  fill(100, 205, 255, 210);
  pushMatrix();
  translate(0, -26 + wave, 0);
  box(102, 3, 82);
  popMatrix();

  noFill();
  stroke(195, 215, 232, 185);
  strokeWeight(2.0f);
  box(108, 96, 88);
  addLabel("Water Tank", 0, -56, 0, colColdWater);
  popStyle();
  popMatrix();

  // --- Cold Water Outlet Pipe Path ---
  noStroke();
  fill(colSteel);
  drawPipe(-280, 175, 72,  -195, 175, 112, 6);
  drawPipe(-195, 175, 112, -50,  175, 112, 6);
  drawPipe(-50,  175, 112, -50,  156, 112, 6);

  drawFlowParticles(-280, 175, 72,  -195, 175, 112, 3, 3.8f, colColdWater, 0.55f);
  drawFlowParticles(-195, 175, 112, -50,  175, 112, 4, 3.8f, colColdWater, 0.60f);

  // --- Water Flow Control Valve ---
  pushMatrix();
  pushStyle();
  translate(-195, 175, 112);
  fill(colBrass);
  noStroke();
  drawCylZ(11, 14, 14);
  translate(0, -18, 0);
  drawCylY(3.5f, 22, 10);
  translate(0, -11, 0);
  rotateY(animPhase * 0.25f);
  stroke(220, 62, 56);
  strokeWeight(3.0f);
  noFill();
  drawWheelXZ(14, 16);
  line(-14, 0, 0, 14, 0, 0);
  line(0, 0, -14, 0, 0, 14);
  popStyle();
  popMatrix();

  fill(colDarkMetal);
  noStroke();
  drawPipe(-195, 175, 112, -195, 195, 112, 4.5f);
  addLabel("Flow Valve", -195, 134, 112, colBrass);

  // --- Rotameter / Water Flow Meter (mw) ---
  pushMatrix();
  pushStyle();
  translate(-50, 118, 112);
  fill(colBrass);
  noStroke();
  pushMatrix(); translate(0, 38, 0);  drawCylY(13, 10, 14); popMatrix();
  pushMatrix(); translate(0, -38, 0); drawCylY(13, 10, 14); popMatrix();
  fill(170, 225, 255, 85);
  stroke(210, 238, 255, 140);
  strokeWeight(1.0f);
  drawCylY(9.5f, 68, 14);
  float bobY = 12 - constrain(valMw / 180.0f, 0.0f, 1.0f) * 32 + sin(animPhase * 5.0f) * 2.2f;
  fill(245, 90, 50);
  noStroke();
  pushMatrix(); translate(0, bobY, 0); drawCylY(6.5f, 10, 12); popMatrix();
  pushMatrix();
  translate(22, 0, 6);
  fill(238, 244, 248);
  noStroke();
  drawCylZ(13, 6, 16);
  rotateZ(animPhase * 1.8f);
  stroke(220, 48, 48);
  strokeWeight(2.0f);
  line(0, 0, 4, 0, -9, 4);
  popMatrix();
  addLabel("Rotameter mw", 0, -56, 0, colColdWater);
  popStyle();
  popMatrix();

  fill(colDarkMetal);
  noStroke();
  drawPipe(-50, 175, 112, -50, 195, 112, 4.5f);

  // --- Pipe from Rotameter -> Thermometer tw1 -> Engine Jacket ---
  fill(colSteel);
  noStroke();
  drawPipe(-50, 80, 112, -12, 80, 112, 5.5f);
  drawPipe(-12, 80, 112, -12, 80, 0,   5.5f);
  drawPipe(-12, 80, 0,    16, 80, 0,   5.5f);
  drawFlowParticles(-50, 80, 112, -12, 80, 112, 2, 3.3f, colColdWater, 0.7f);
  drawFlowParticles(-12, 80, 112, -12, 80, 0,   3, 3.3f, colColdWater, 0.7f);

  drawThermometer(-12, 80, 58, constrain(map(val_tw1, 20, 90, 0.15f, 0.9f), 0.1f, 0.95f), colColdWater);
  addLabel("tw1:" + nf(val_tw1, 0, 0) + "C", -12, 24, 58, colColdWater);

  // --- Hot Water Outlet Pipe + Thermometer tw2 ---
  fill(colCopper);
  noStroke();
  drawPipe(104, -18, -12, 134, -18, -12, 5.5f);
  drawPipe(134, -18, -12, 134, -85, -36, 5.5f);
  drawPipe(134, -85, -36, 170, -85, -36, 5.5f);
  drawFlowParticles(104, -18, -12, 134, -18, -12, 2, 3.4f, colHotWater, 0.8f);
  drawFlowParticles(134, -18, -12, 134, -85, -36, 3, 3.4f, colHotWater, 0.8f);

  drawThermometer(134, -46, -24, constrain(map(val_tw2, 20, 90, 0.2f, 0.95f), 0.1f, 0.98f), colHotWater);
  addLabel("tw2:" + nf(val_tw2, 0, 0) + "C", 134, -104, -24, colHotWater);

  // --- Branch Cooling Water Pipe to Brake Drum ---
  fill(colSteel);
  noStroke();
  drawPipe(-50, 175, 112, -50, 175, -52, 4.2f);
  drawPipe(-50, 175, -52, 260, 175, -52, 4.2f);
  drawPipe(260, 175, -52, 260, 88,  -52, 4.2f);
  drawPipe(260, 88,  -52, 260, 88,  -24, 4.2f);
  drawFlowParticles(120, 175, -52, 260, 175, -52, 3, 2.8f, colColdWater, 0.5f);
  drawFlowParticles(260, 175, -52, 260, 88,  -52, 2, 2.8f, colColdWater, 0.5f);
}

// ============================================================================
// 2. DIESEL FUEL SYSTEM
// ============================================================================
void drawFuelSystem() {
  fill(colDarkMetal);
  noStroke();
  drawPipe(-378, -10, -96, -378, 195, -96, 4);
  drawPipe(-292, -10, -96, -292, 195, -96, 4);
  drawPipe(-378, -10, -34, -378, 195, -34, 4);
  drawPipe(-292, -10, -34, -292, 195, -34, 4);

  pushMatrix();
  pushStyle();
  translate(-335, -48, -65);
  fill(228, 166, 36, 185);
  noStroke();
  pushMatrix(); translate(0, 8, 0); box(84, 54, 58); popMatrix();
  noFill();
  stroke(218, 224, 232, 190);
  strokeWeight(1.8f);
  box(90, 72, 64);
  addLabel("Fuel Tank", 0, -48, 0, colDiesel);
  popStyle();
  popMatrix();

  fill(colBrass);
  noStroke();
  drawPipe(-335, -12, -65, -335, 15, -65, 3.8f);
  drawPipe(-335, 15, -65,  -242, 15, -65, 3.8f);
  drawPipe(-242, 15, -65,  -120, 15, -65, 3.8f);

  drawFuelValve(-268, 15, -65, valve1Open);
  addLabel(valve1Open ? "V1:OPEN" : "V1:SHUT", -268, -16, -65, valve1Open ? colBP : colHotWater);

  pushMatrix();
  pushStyle();
  translate(-242, -38, -65);
  float dHeight = max(2.0f, buretteFill * 86.0f);
  fill(colDiesel);
  noStroke();
  pushMatrix();
  translate(0, 44.0f - dHeight * 0.5f, 0);
  drawCylY(6.5f, dHeight, 12);
  popMatrix();
  fill(230, 240, 250, 70);
  stroke(210, 228, 240, 155);
  strokeWeight(1.0f);
  drawCylY(9.0f, 102, 14);
  stroke(255, 255, 255, 185);
  strokeWeight(1.2f);
  for (int i = 0; i <= 10; i++) {
    float ty = -42 + i * 8.6f;
    line(-9.5f, ty, 2, -4.0f, ty, 8.8f);
  }
  addLabel("Burette", 0, -64, 0, colDiesel);
  popStyle();
  popMatrix();

  drawFuelValve(-210, 15, -65, true);

  pushMatrix();
  pushStyle();
  translate(-172, 24, -65);
  fill(colSteel);
  noStroke();
  drawCylY(13, 38, 14);
  fill(colDarkMetal);
  pushMatrix(); translate(0, -18, 0); drawCylY(15, 8, 14); popMatrix();
  drawPipe(0, 18, 0, 0, 171, 0, 3.2f);
  addLabel("Filter", 0, -34, 0, colSteel);
  popStyle();
  popMatrix();

  pushMatrix();
  pushStyle();
  translate(-120, 24, -65);
  fill(colDarkMetal);
  stroke(120, 134, 148);
  strokeWeight(1.0f);
  box(34, 42, 30);
  float pulse = (curStroke == 2 && (degrees(crankAngle) % 720.0f) < 405.0f) ? -6.0f : 0.0f;
  fill(colBrass);
  noStroke();
  pushMatrix(); translate(0, -24 + pulse, 0); drawCylY(6, 18, 12); popMatrix();
  fill(colDarkMetal);
  drawPipe(0, 20, 0, 0, 171, 0, 3.8f);
  addLabel("Inj. Pump", 0, -44, 0, colBrass);
  popStyle();
  popMatrix();

  fill(colBrass);
  noStroke();
  drawPipe(-120, 0, -65,    -120, -142, -65, 3.2f);
  drawPipe(-120, -142, -65,  60,  -142,  0,  3.2f);
  drawPipe(60,   -142,  0,   60,  -104,  0,  3.2f);

  if (valve1Open) {
    drawFlowParticles(-335, 15, -65, -268, 15, -65, 2, 2.5f, colDiesel, 0.55f);
  }
  float fSpeed = valve1Open ? 0.65f : 0.45f;
  drawFlowParticles(-242, 15, -65, -120, 15, -65, 3, 2.6f, colDiesel, fSpeed);
  drawFlowParticles(-120, -142, -65, 60, -142, 0, 4, 2.6f, colDiesel, 0.95f);
}

// ============================================================================
// 3. AIR INTAKE SYSTEM
// ============================================================================
void drawAirSystem() {
  fill(colDarkMetal);
  noStroke();
  drawPipe(-198, 72, 42, -198, 195, 42, 4);
  drawPipe(-132, 72, 42, -132, 195, 42, 4);
  drawPipe(-198, 72, 88, -198, 195, 88, 4);
  drawPipe(-132, 72, 88, -132, 195, 88, 4);

  pushMatrix();
  pushStyle();
  translate(-165, 30, 65);
  fill(88, 112, 134, 155);
  stroke(185, 210, 228, 190);
  strokeWeight(1.5f);
  box(82, 86, 62);

  pushMatrix();
  translate(-42, 0, 0);
  fill(colBrass);
  noStroke();
  box(5, 36, 36);
  fill(16, 26, 38);
  drawCylX(8, 7, 14);
  popMatrix();

  drawFlowParticles(-92, 0, 0, -40, 0, 0, 3, 2.8f, colAir, 0.8f);
  addLabel("Air / Orifice", -48, 22, 10, colAir);

  drawThermometer(-12, -46, 0, constrain(map(val_ta, 15, 55, 0.25f, 0.85f), 0.1f, 0.95f), colAir);
  addLabel("ta:" + nf(val_ta, 0, 0) + "C", -12, -88, 0, colAir);
  popStyle();
  popMatrix();

  pushMatrix();
  pushStyle();
  translate(-104, 24, 72);
  fill(232, 238, 244);
  noStroke();
  box(34, 84, 5);
  stroke(45, 58, 70);
  strokeWeight(1.0f);
  for (int i = -32; i <= 32; i += 8) {
    line(-14, i, 3, 14, i, 3);
  }
  fill(colSteel);
  noStroke();
  drawPipe(-20, -34, -7, -8, -34, 5.5f, 2.5f);

  float fluct = sin(animPhase * 4.5f) * 1.1f;
  float h1Pix = constrain(map(val_h1, 0, 12, 8, 56) + fluct, 4, 60);
  float h2Pix = constrain(map(val_h2, 0, 12, 8, 56) - fluct, 4, 60);

  fill(colColdWater);
  noStroke();
  pushMatrix();
  translate(-8, 28 - h1Pix * 0.5f, 5.5f);
  drawCylY(3.6f, h1Pix, 10);
  popMatrix();
  pushMatrix();
  translate(8, 28 - h2Pix * 0.5f, 5.5f);
  drawCylY(3.6f, h2Pix, 10);
  popMatrix();
  pushMatrix();
  translate(0, 28, 5.5f);
  drawCylX(3.6f, 16, 10);
  popMatrix();
  fill(210, 235, 255, 60);
  stroke(185, 210, 225, 175);
  strokeWeight(0.8f);
  pushMatrix(); translate(-8, -2, 5.5f); drawCylY(4.8f, 64, 10); popMatrix();
  pushMatrix(); translate(8, -2, 5.5f);  drawCylY(4.8f, 64, 10); popMatrix();

  addLabel("Mano h=" + nf(abs(val_h1 - val_h2), 0, 1) + "cm", 0, -56, 0, colAir);
  popStyle();
  popMatrix();

  fill(colSteel);
  noStroke();
  drawPipe(-148, -12, 65, -148, -88, 65, 6.2f);
  drawPipe(-148, -88, 65,  36,  -88,  0, 6.2f);
  drawPipe(36,   -88,  0,  36,  -54,  0, 6.2f);

  float airFlowRate = (curStroke == 0) ? 1.5f : 0.45f;
  drawFlowParticles(-148, -88, 65, 36, -88, 0, 4, 3.3f, colAir, airFlowRate);
}

// ============================================================================
// 4. FOUR-STROKE DIESEL ENGINE CUTAWAY (BEHIND BRAKE DRUM: Z = -55)
// ============================================================================
void drawDieselEngine() {
  pushMatrix();
  pushStyle();
  // Engine placed BEHIND the Brake Drum along Z (-55)
  translate(60, 0, -55);

  fill(colDarkMetal);
  noStroke();
  pushMatrix(); translate(0, 168, 0); box(112, 54, 96); popMatrix();

  pushMatrix();
  translate(0, 115, -18);
  drawCylZ(48, 56, 20);
  popMatrix();

  float rCrank = 28.0f;
  float lRod   = 78.0f;
  float theta  = crankAngle;
  float cx = rCrank * sin(theta);
  float cy = 115.0f - rCrank * cos(theta);
  float underRoot = max(0.0f, lRod * lRod - cx * cx);
  float py = cy - sqrt(underRoot);

  pushMatrix();
  translate(0, 115, 0);
  fill(colSteel);
  noStroke();
  drawCylZ(12, 76, 16);
  pushMatrix();
  rotateZ(theta);
  fill(120, 132, 145);
  pushMatrix(); translate(0, -14, -4); box(24, 36, 12); popMatrix();
  fill(88, 98, 112);
  pushMatrix(); translate(0, 18, -4);  box(36, 18, 12); popMatrix();
  fill(colBrass);
  pushMatrix(); translate(0, -rCrank, 10); drawCylZ(7.5f, 20, 14); popMatrix();
  popMatrix();
  popMatrix();

  fill(185, 194, 205);
  noStroke();
  drawPipe(cx, cy, 10, 0, py, 10, 6.2f);

  float deg = degrees(crankAngle) % 720.0f;
  int gasCol;
  if (deg < 180.0f) {
    gasCol = color(70, 185, 255, 140);
  } else if (deg < 360.0f) {
    float p = (deg - 180.0f) / 180.0f;
    gasCol = lerpColor(color(70, 185, 255, 155), color(255, 215, 70, 215), p);
  } else if (deg < 540.0f) {
    float p = (deg - 360.0f) / 180.0f;
    gasCol = lerpColor(color(255, 245, 130, 245), color(235, 92, 32, 170), p);
  } else {
    float p = (deg - 540.0f) / 180.0f;
    gasCol = lerpColor(color(210, 100, 50, 155), color(120, 120, 125, 120), p);
  }

  float crownY = py - 18.0f;
  float gasH   = max(4.0f, crownY - (-30.0f));
  pushMatrix();
  translate(0, -30.0f + gasH * 0.5f, 0);
  fill(gasCol);
  noStroke();
  drawCylY(31.5f, gasH, 18);
  popMatrix();

  pushMatrix();
  translate(0, py, 0);
  fill(205, 214, 224);
  noStroke();
  drawCylY(31.5f, 36, 18);
  fill(50, 56, 66);
  pushMatrix(); translate(0, -12, 0); drawCylY(32.5f, 2.8f, 18); popMatrix();
  pushMatrix(); translate(0, -6,  0); drawCylY(32.5f, 2.8f, 18); popMatrix();
  pushMatrix(); translate(0,  0,  0); drawCylY(32.5f, 2.8f, 18); popMatrix();
  fill(colBrass);
  pushMatrix(); translate(0, 4, 14); drawCylZ(6.5f, 18, 12); popMatrix();
  popMatrix();

  pushMatrix();
  translate(0, 22, 0);
  int jacketWater = lerpColor(colColdWater, colHotWater, 0.35f + 0.15f * sin(animPhase * 2.0f));
  fill(jacketWater, 165);
  noStroke();
  drawCutawayCylY(36.0f, 45.0f, 96.0f, -PI * 0.85f, PI * 0.85f, 18);
  fill(88, 98, 112, 232);
  drawCutawayCylY(45.5f, 51.0f, 102.0f, -PI * 0.72f, PI * 0.72f, 18);
  popMatrix();

  pushMatrix();
  translate(0, -44, 0);
  fill(colDarkMetal);
  stroke(130, 142, 156);
  strokeWeight(1.0f);
  box(106, 28, 92);
  popMatrix();

  float inOpen = (deg < 180.0f) ? sin(radians(deg)) * 12.0f : 0.0f;
  drawPoppetValve(-24, -46 + inOpen, 0, colAir);

  float exOpen = (deg > 540.0f) ? sin(radians(deg - 540.0f)) * 12.0f : 0.0f;
  drawPoppetValve(24, -46 + exOpen, 0, colHotWater);

  pushMatrix();
  translate(0, -76, 0);
  fill(colBrass);
  noStroke();
  drawCylY(6.5f, 54, 12);
  pushMatrix(); translate(0, -24, 0); fill(colSteel); drawCylY(10, 12, 12); popMatrix();
  popMatrix();

  if (deg >= 345.0f && deg <= 405.0f) {
    float flash = sin(map(deg, 345.0f, 405.0f, 0.0f, PI));
    pushMatrix();
    translate(0, -24, 0);
    fill(255, 240, 120, 160 + flash * 90);
    noStroke();
    drawConeDown(18.0f * flash + 4.0f, 22.0f, 12);
    popMatrix();
  }

  addLabel("Injector", 0, -110, 0, colBrass);
  addLabel("4-Stroke Engine", 0, 198, 46, colBP);

  fill(colSteel);
  noStroke();
  drawPipe(42, 115, 30, 198, 52, 55, 7.5f);
  popStyle();
  popMatrix();
}

// ============================================================================
// 5. EXHAUST PIPE & DIGITAL TEMPERATURE INDICATOR (tg)
// ============================================================================
void drawExhaustSystem() {
  fill(colDarkMetal);
  noStroke();
  drawPipe(96, -42, -55,  146, -42, -55,  7.8f);
  drawPipe(146, -42, -55, 146, -138, -55, 7.8f);

  pushMatrix();
  translate(146, -98, -55);
  fill(78, 86, 98);
  noStroke();
  drawCylY(14, 34, 14);
  popMatrix();

  fill(colSteel);
  noStroke();
  drawPipe(146, -62, -55, 172, -62, -32, 2.6f);

  pushMatrix();
  pushStyle();
  translate(172, -62, -32);
  fill(22, 28, 36);
  stroke(colGas);
  strokeWeight(1.5f);
  box(32, 20, 10);
  popStyle();
  popMatrix();

  float puffSpeed = (curStroke == 3) ? 1.55f : 0.75f;
  noStroke();
  sphereDetail(7);
  for (int i = 0; i < 6; i++) {
    float p = (animPhase * puffSpeed * 0.55f + i / 6.0f) % 1.0f;
    float ex = 146 + sin(p * 6.0f + i) * (5.0f + p * 12.0f);
    float ey = -140 - p * 72.0f;
    float ez = -55 + cos(p * 5.0f + i) * 5.0f;
    float r  = 4.5f + p * 12.0f;
    int sc = lerpColor(color(245, 130, 58, 210), color(140, 145, 155, 25), p);
    pushMatrix();
    translate(ex, ey, ez);
    fill(sc);
    sphere(r);
    popMatrix();
  }
  addLabel("tg:" + nf(val_tg, 0, 0) + "C", 162, -136, -32, colGas);
}

// ============================================================================
// 6. BRAKE DRUM DYNAMOMETER (IN FRONT OF ENGINE: Z = +55)
// ============================================================================
void drawBrakeDynamometer() {
  float drumX = 260.0f;
  float drumY = 52.0f;
  float drumZ = 55.0f;
  float drumR = 68.0f;
  float leftRopeX  = drumX - drumR - 2.5f;
  float rightRopeX = drumX + drumR + 2.5f;

  fill(colDarkMetal);
  noStroke();
  drawPipe(182, 195, drumZ, 182, -124, drumZ, 6.0f);
  drawPipe(362, 195, drumZ, 362, -124, drumZ, 6.0f);
  drawPipe(176, -124, drumZ, 368, -124, drumZ, 7.0f);
  drawPipe(leftRopeX, -124, drumZ, leftRopeX, -124, drumZ + 12, 5.0f);

  drawPipe(drumX, drumY, drumZ - 24, drumX, 195, drumZ - 24, 9.0f);

  pushMatrix();
  pushStyle();
  translate(drumX, drumY, drumZ);
  fill(132, 142, 154);
  noStroke();
  drawRingZ(drumR - 12, drumR, 28, 28);
  fill(colSteel);
  drawCylZ(16, 36, 16);

  pushMatrix();
  rotateZ(crankAngle * 0.5f);
  fill(96, 108, 122);
  for (int s = 0; s < 6; s++) {
    pushMatrix();
    rotateZ(s * TWO_PI / 6.0f);
    translate(drumR * 0.45f, 0, 0);
    box(drumR * 0.72f, 9, 12);
    popMatrix();
  }
  popMatrix();

  stroke(colRope);
  strokeWeight(5.2f);
  noFill();
  beginShape();
  for (int i = 0; i <= 20; i++) {
    float a = PI + (PI * i / 20.0f);
    vertex(cos(a) * (drumR + 2.5f), sin(a) * (drumR + 2.5f), 0);
  }
  endShape();
  popStyle();
  popMatrix();

  fill(colRope);
  noStroke();
  drawPipe(leftRopeX, drumY, drumZ, leftRopeX, -34, drumZ, 2.8f);

  pushMatrix();
  pushStyle();
  translate(leftRopeX, -78, drumZ);
  fill(colSteel);
  noStroke();
  drawPipe(0, -46, 0, 0, -20, 0, 2.8f);
  fill(238, 244, 248);
  stroke(colDarkMetal);
  strokeWeight(1.5f);
  drawCylZ(19, 10, 18);
  float nAng = map(valW1, 0.0f, 6.0f, -2.2f, 2.2f) + sin(animPhase * 9.0f) * 0.03f;
  pushMatrix();
  rotateZ(nAng);
  stroke(228, 48, 42);
  strokeWeight(2.4f);
  line(0, 0, 6.5f, 0, -14, 6.5f);
  popMatrix();
  float stretch = 22.0f + valW1 * 2.2f + sin(animPhase * 7.0f) * 0.8f;
  pushMatrix();
  translate(0, 19, 0);
  stroke(colSteel);
  strokeWeight(2.2f);
  noFill();
  drawHelixSpring(5.5f, stretch, 6, 36);
  popMatrix();
  addLabel("W1:" + nf(valW1, 0, 1) + "kg", 0, -34, 0, colBrass);
  popStyle();
  popMatrix();

  fill(colRope);
  noStroke();
  drawPipe(rightRopeX, drumY, drumZ, rightRopeX, 152, drumZ, 2.8f);

  pushMatrix();
  pushStyle();
  translate(rightRopeX, 152, drumZ);
  fill(colDarkMetal);
  noStroke();
  drawCylY(24, 5, 16);
  int numDisks = max(1, round(valW2 / 2.0f));
  float bob = sin(animPhase * 5.0f) * 0.6f;
  for (int i = 0; i < numDisks; i++) {
    fill((i % 2 == 0) ? color(86, 94, 108) : color(112, 122, 138));
    pushMatrix();
    translate(0, -5 - i * 6.5f + bob, 0);
    drawCylY(20.0f - (i * 0.35f), 5.6f, 16);
    popMatrix();
  }
  addLabel("W2:" + nf(valW2, 0, 0) + "kg", 0, -numDisks * 6.5f - 22, 0, colSteel);
  popStyle();
  popMatrix();

  addLabel("Brake Drum D", drumX, drumY + drumR + 20, drumZ, colText);
}

// ============================================================================
// 2D PROJECTED LABELS & HUD PANELS
// ============================================================================
void addLabel(String txt, float x, float y, float z, int c) {
  if (lblCount >= MAX_LABELS) return;
  float sx = screenX(x, y, z);
  float sy = screenY(x, y, z);
  lblTxt[lblCount] = txt;
  lblX[lblCount]   = sx;
  lblY[lblCount]   = sy;
  lblCol[lblCount] = c;
  lblCount++;
}

void drawProjectedLabels() {
  pushStyle();
  float ts = max(9.0f, min(width, height) * 0.020f);
  textSize(ts);
  textAlign(CENTER, CENTER);
  float maxX = (panelMode == 4) ? width - 20 : width * 0.695f;

  for (int i = 0; i < lblCount; i++) {
    float lx = lblX[i];
    float ly = lblY[i];
    if (lx < 16 || lx > maxX || ly < 46 || ly > height - 64) continue;

    float tw = textWidth(lblTxt[i]) + 10;
    float th = ts + 6;
    noStroke();
    fill(10, 16, 26, 185);
    rect(lx - tw * 0.5f, ly - th * 0.5f, tw, th, 4);
    fill(lblCol[i]);
    rect(lx - tw * 0.5f, ly - th * 0.5f, 3, th, 2);
    fill(242, 248, 255);
    text(lblTxt[i], lx + 1.5f, ly - 0.5f);
  }
  popStyle();
}

void drawTopTitle() {
  pushStyle();
  float ts = max(11.0f, min(width, height) * 0.029f);
  float barW = (panelMode == 4) ? width - 20 : width * 0.69f;
  float barH = ts * 1.95f;

  noStroke();
  fill(colUIbg);
  rect(10, 8, barW, barH, 8);

  boolean showTimer = (!valve1Open || testComplete);
  float chipW = showTimer ? min(barW * 0.34f, ts * 9.8f) : 0.0f;
  float maxTextW = barW - chipW - 26.0f;

  String titleStr = "4-STROKE DIESEL HEAT BALANCE (3D)";
  textSize(ts);
  if (textWidth(titleStr) > maxTextW) {
    titleStr = "DIESEL HEAT BALANCE (3D)";
  }
  fill(colAccent);
  textAlign(LEFT, CENTER);
  text(titleStr, 22, 8 + ts * 0.68f);

  float subTs = ts * 0.66f;
  textSize(subTs);
  String stInfo = "Stroke: " + strokeNames[curStroke] +
                  " | N=" + nf(valN, 0, 0) + " rpm" +
                  " | W=" + nf(valWnet, 0, 1) + " kg" +
                  " | Re=" + nf(valRe, 0, 3) + " m";
  if (textWidth(stInfo) > maxTextW) {
    stInfo = strokeNames[curStroke] + " | " + nf(valN, 0, 0) + "rpm | W=" + nf(valWnet, 0, 1) + "kg";
  }
  fill(190, 210, 228);
  text(stInfo, 22, 8 + ts * 1.48f);

  if (showTimer) {
    float bx = 10 + barW - chipW - 8;
    fill(testComplete ? color(40, 150, 95, 225) : color(195, 118, 26, 225));
    rect(bx, 13, chipW, barH - 10, 6);
    fill(255);
    textAlign(CENTER, CENTER);
    textSize(constrain(chipW * 0.095f, 8.5f, ts * 0.66f));
    float ccUsed = (1.0f - buretteFill) * FUEL_VOL;
    text("10cc: " + nf(ccUsed, 0, 1) + "cc (" + nf(buretteElapsed, 0, 1) + "s)",
         bx + chipW * 0.5f, 8 + barH * 0.5f);
  }
  popStyle();
}

void drawSidePanel() {
  if (panelMode == 4) return;
  pushStyle();

  float px = width * 0.705f;
  float py = 8;
  float pw = width - px - 10;
  float ph = height - constrain(height * 0.095f, 40, 56) - 24;

  noStroke();
  fill(colUIbg);
  rect(px, py, pw, ph, 10);
  stroke(colAccent, 95);
  strokeWeight(1.2f);
  noFill();
  rect(px, py, pw, ph, 10);

  float ts = max(9.0f, min(pw * 0.044f, ph * 0.036f));
  float xL = px + 11;
  float xR = px + pw - 11;
  float cy = py + ts * 1.15f;

  noStroke();
  fill(colAccent);
  textAlign(LEFT, CENTER);
  textSize(ts * 1.05f);
  String[] titles = { "LIVE MONITOR", "MODEL CALCULATIONS", "HEAT BALANCE SHEET", "ALL READINGS" };
  text(titles[panelMode], xL, cy);
  cy += ts * 0.95f;
  stroke(90, 120, 150, 120);
  line(xL, cy, xR, cy);
  cy += ts * 0.55f;

  float bodyBottom = py + ph - 8;
  float bodyH = max(60.0f, bodyBottom - cy);

  if (panelMode == 0) {
    float diam = min(pw * 0.44f, bodyH * 0.36f);
    float dcx = px + pw * 0.5f;
    float dcy = cy + diam * 0.52f;
    drawBalanceDonut(dcx, dcy, diam);
    cy = dcy + diam * 0.56f;

    float remH = max(40.0f, bodyBottom - cy);
    float rowStep = remH / 9.8f;
    float rts = constrain(min(ts * 0.90f, rowStep * 0.68f), 7.5f, 15.0f);

    cy = drawLegendRow(xL, xR, cy + rowStep * 0.35f, rts, rowStep, colBP,  "Q_BP (Work)",   nf(valQBP, 0, 1) + " (" + nf(valPctBP, 0, 1) + "%)");
    cy = drawLegendRow(xL, xR, cy, rts, rowStep, colCW,  "Q_cw (Water)",  nf(valQcw, 0, 1) + " (" + nf(valPctCW, 0, 1) + "%)");
    cy = drawLegendRow(xL, xR, cy, rts, rowStep, colGas, "Q_g (Exhaust)", nf(valQg, 0, 1)  + " (" + nf(valPctG, 0, 1)  + "%)");
    cy = drawLegendRow(xL, xR, cy, rts, rowStep, colUA,  "Q_u-a (Loss)",  nf(valQua, 0, 1) + " (" + nf(valPctUA, 0, 1) + "%)");

    stroke(90, 120, 150, 110);
    line(xL, cy - rowStep * 0.12f, xR, cy - rowStep * 0.12f);
    cy += rowStep * 0.42f;

    drawKV(xL, xR, cy, rts, "Fuel (TFC)",   nf(valTFC, 0, 4) + " kg/hr"); cy += rowStep;
    drawKV(xL, xR, cy, rts, "Brake Power",  nf(valBP, 0, 4) + " kW");     cy += rowStep;
    drawKV(xL, xR, cy, rts, "Heat Sup. Qs", nf(valQs, 0, 1) + " kJ/hr");  cy += rowStep;
    drawKV(xL, xR, cy, rts, "Water mw",     nf(valMw, 0, 1) + " kg/hr");  cy += rowStep;
    drawKV(xL, xR, cy, rts, "Exhaust mg",   nf(valMg, 0, 2) + " kg/hr");
  }
  else if (panelMode == 1) {
    float step = bodyH / 15.1f;
    float cts = constrain(min(ts * 0.85f, step * 0.68f), 7.2f, 14.0f);
    cy += step * 0.35f;
    drawKV(xL, xR, cy, cts, "TFC (10cc," + nf(val_t, 0, 1) + "s)", nf(valTFC, 0, 4) + " kg/h"); cy += step;
    drawKV(xL, xR, cy, cts, "Re = (D+d)/2",            nf(valRe, 0, 3) + " m");                  cy += step;
    drawKV(xL, xR, cy, cts, "BP (kW)",                 nf(valBP, 0, 4) + " kW");                 cy += step;
    drawKV(xL, xR, cy, cts, "Qs = TFC*44000",          nf(valQs, 0, 1) + " kJ/h");               cy += step;
    drawKV(xL, xR, cy, cts, "Q_BP = 3600*BP",          nf(valQBP, 0, 1) + " kJ/h");              cy += step;
    drawKV(xL, xR, cy, cts, "mw (flow meter)",         nf(valMw, 0, 1) + " kg/h");               cy += step;
    drawKV(xL, xR, cy, cts, "Q_cw = mw*cpw*dT",        nf(valQcw, 0, 1) + " kJ/h");              cy += step;
    drawKV(xL, xR, cy, cts, "rho_RTP (at ta)",         nf(valRhoRTP, 0, 4) + " kg/m3");          cy += step;
    drawKV(xL, xR, cy, cts, "Air head H",              nf(valH_air, 0, 2) + " m");               cy += step;
    drawKV(xL, xR, cy, cts, "Orifice area Ao",         nf(valAreaO * 10000, 0, 3) + " cm2");     cy += step;
    drawKV(xL, xR, cy, cts, "Air vol Va",              nf(valVa, 0, 5) + " m3/s");               cy += step;
    drawKV(xL, xR, cy, cts, "ma = Va*3600*rho_RTP",    nf(valMa, 0, 2) + " kg/h");               cy += step;
    drawKV(xL, xR, cy, cts, "Gas mass mg=ma+mf",       nf(valMg, 0, 2) + " kg/h");               cy += step;
    drawKV(xL, xR, cy, cts, "Q_g = mg*cpg*dT",         nf(valQg, 0, 1) + " kJ/h");               cy += step;
    drawKV(xL, xR, cy, cts, "Q_u-a = Qs-Sum",          nf(valQua, 0, 1) + " kJ/h");
  }
  else if (panelMode == 2) {
    // --- HEAT BALANCE SHEET + STACKED BAR + TABLE ---
    float tableH = bodyH * 0.66f;
    float graphH = bodyH * 0.34f;
    drawHeatBalanceTable(xL, cy, xR - xL, tableH, ts * 0.86f);

    float gy = cy + tableH + 8;
    float bw = xR - xL;
    float bh = constrain(graphH * 0.34f, 12.0f, 26.0f);
    fill(190, 212, 232);
    textAlign(LEFT, CENTER);
    textSize(ts * 0.82f);
    text("HEAT DISTRIBUTION (% OF Qs)", xL, gy);

    float p1 = max(0.0f, valPctBP);
    float p2 = max(0.0f, valPctCW);
    float p3 = max(0.0f, valPctG);
    float p4 = max(0.0f, valPctUA);
    float pSum = max(0.01f, p1 + p2 + p3 + p4);

    float by = gy + ts * 0.85f;
    float w1 = bw * p1 / pSum;
    float w2 = bw * p2 / pSum;
    float w3 = bw * p3 / pSum;
    float w4 = max(0.0f, bw - w1 - w2 - w3);
    float bx = xL;
    noStroke();
    fill(colBP);  rect(bx, by, w1, bh); bx += w1;
    fill(colCW);  rect(bx, by, w2, bh); bx += w2;
    fill(colGas); rect(bx, by, w3, bh); bx += w3;
    fill(colUA);  rect(bx, by, w4, bh);

    // Mini bar chart for kJ/hr below stacked bar
    float bgy = by + bh + 8;
    float bgH = max(20.0f, (cy + bodyH) - bgy);
    drawMiniBars(xL, bgy, bw, bgH, ts * 0.72f);
  }
  else if (panelMode == 3) {
    float step = bodyH / 16.0f;
    float tts = constrain(min(ts * 0.82f, step * 0.68f), 7.0f, 13.5f);
    cy += step * 0.35f;
    drawKV(xL, xR, cy, tts, "Speed (N)",          nf(valN, 0, 0) + " rpm");                         cy += step;
    drawKV(xL, xR, cy, tts, "Spring Bal. (w1)",   nf(valW1, 0, 1) + " kg");                         cy += step;
    drawKV(xL, xR, cy, tts, "Dead Weight (w2)",   nf(valW2, 0, 1) + " kg");                         cy += step;
    drawKV(xL, xR, cy, tts, "Net Load (W)",       nf(valWnet, 0, 1) + " kg");                       cy += step;
    drawKV(xL, xR, cy, tts, "Fuel Vol (x)",       nf(FUEL_VOL, 0, 0) + " cc");                      cy += step;
    drawKV(xL, xR, cy, tts, "Fuel Time (t)",      nf(val_t, 0, 1) + " sec");                        cy += step;
    drawKV(xL, xR, cy, tts, "Mano h1 / h2",       nf(val_h1, 0, 1) + " / " + nf(val_h2, 0, 1) + " cm"); cy += step;
    drawKV(xL, xR, cy, tts, "Diff Head (h)",      nf(val_h_m, 0, 3) + " m");                        cy += step;
    drawKV(xL, xR, cy, tts, "Ambient Temp (ta)",  nf(val_ta, 0, 1) + " C");                         cy += step;
    drawKV(xL, xR, cy, tts, "Water In (tw1)",     nf(val_tw1, 0, 1) + " C");                        cy += step;
    drawKV(xL, xR, cy, tts, "Water Out (tw2)",    nf(val_tw2, 0, 1) + " C");                        cy += step;
    drawKV(xL, xR, cy, tts, "Exhaust Temp (tg)",  nf(val_tg, 0, 1) + " C");                         cy += step;
    drawKV(xL, xR, cy, tts, "Flow n x m_rev",     nf(val_nRev, 0, 0) + " x " + nf(val_mRev, 0, 1) + " kg"); cy += step;
    drawKV(xL, xR, cy, tts, "Flow Time (T)",      nf(val_Tflow, 0, 1) + " s");                      cy += step;
    drawKV(xL, xR, cy, tts, "Drum / Rope (D/d)",  nf(valD_mm, 0, 0) + " / " + nf(val_d_mm, 0, 0) + " mm"); cy += step;
    drawKV(xL, xR, cy, tts, "Orifice Dia (do)",   nf(val_do_mm, 0, 0) + " mm");
  }
  popStyle();
}

// Actual formatted Heat Balance Table for Panel Mode 2
void drawHeatBalanceTable(float x, float y, float w, float h, float ts) {
  float rowH = h / 7.2f;
  float colNo   = w * 0.09f;
  float colDesc = w * 0.47f;
  float colKJ   = w * 0.23f;
  float colPct  = w * 0.21f;

  float sumQ = valQBP + valQcw + valQg + valQua;
  float sumP = valPctBP + valPctCW + valPctG + valPctUA;

  stroke(90, 125, 160, 180);
  strokeWeight(1.0f);
  noFill();
  rect(x, y, w, h);

  // Header bar
  noStroke();
  fill(24, 64, 104, 235);
  rect(x + 1, y + 1, w - 2, rowH);
  fill(colAccent);
  textAlign(CENTER, CENTER);
  textSize(ts * 0.92f);
  text("HEAT BALANCE SHEET (HOUR BASIS)", x + w * 0.5f, y + rowH * 0.5f);

  // Column headers
  float cy = y + rowH;
  fill(22, 46, 72, 230);
  rect(x + 1, cy, w - 2, rowH * 0.85f);
  fill(195, 225, 250);
  textSize(ts * 0.80f);
  text("Sl", x + colNo * 0.5f, cy + rowH * 0.42f);
  textAlign(LEFT, CENTER);
  text("Heat supplied / spent", x + colNo + 4, cy + rowH * 0.42f);
  textAlign(RIGHT, CENTER);
  text("kJ/hr", x + colNo + colDesc + colKJ - 4, cy + rowH * 0.42f);
  text("%", x + w - 5, cy + rowH * 0.42f);

  // Rows
  String[] rows = {
    "Heat supplied by fuel (Qs)",
    "Useful work (Q_BP)",
    "Loss 1: Cooling water (Q_cw)",
    "Loss 2: Exhaust gases (Q_g)",
    "Loss 3: Unaccounted (Q_u-a)",
    "TOTAL"
  };
  float[] qArr = { valQs, valQBP, valQcw, valQg, valQua, sumQ };
  float[] pArr = { 100.0f, valPctBP, valPctCW, valPctG, valPctUA, sumP };
  int[] cArr   = { colAccent, colBP, colCW, colGas, colUA, colText };

  float ry = cy + rowH * 0.85f;
  for (int i = 0; i < 6; i++) {
    if (i % 2 == 0) {
      noStroke();
      fill(16, 26, 40, 150);
      rect(x + 1, ry, w - 2, rowH);
    }
    stroke(65, 95, 125, 130);
    strokeWeight(0.8f);
    line(x, ry, x + w, ry);
    line(x + colNo, ry, x + colNo, ry + rowH);
    line(x + colNo + colDesc, ry, x + colNo + colDesc, ry + rowH);
    line(x + colNo + colDesc + colKJ, ry, x + colNo + colDesc + colKJ, ry + rowH);

    if (i == 5) {
      noStroke();
      fill(110, 150, 190, 60);
      rect(x + 1, ry + 1, w - 2, rowH - 2);
    }

    fill(210, 226, 242);
    textSize(ts * 0.78f);
    textAlign(CENTER, CENTER);
    text(i < 5 ? str(i + 1) : "", x + colNo * 0.5f, ry + rowH * 0.5f);

    textAlign(LEFT, CENTER);
    fill(cArr[i]);
    String desc = rows[i];
    if (textWidth(desc) > colDesc - 6) {
      desc = desc.replace("Heat supplied by ", "").replace("Loss ", "L");
    }
    text(desc, x + colNo + 4, ry + rowH * 0.5f);

    textAlign(RIGHT, CENTER);
    fill(245, 250, 255);
    text(nf(qArr[i], 0, 1), x + colNo + colDesc + colKJ - 4, ry + rowH * 0.5f);
    text(nf(pArr[i], 0, 1) + "%", x + w - 5, ry + rowH * 0.5f);

    ry += rowH;
  }
}

void drawMiniBars(float x, float y, float w, float h, float ts) {
  float[] vals = { max(0.0f, valQBP), max(0.0f, valQcw), max(0.0f, valQg), max(0.0f, valQua) };
  float[] pcts = { valPctBP, valPctCW, valPctG, valPctUA };
  int[] cols   = { colBP, colCW, colGas, colUA };
  String[] nm  = { "BP", "CW", "EXH", "UA" };
  float maxV   = max(1.0f, max(vals[0], max(vals[1], max(vals[2], vals[3]))));

  float rowH = h / 4.3f;
  float barH = constrain(rowH * 0.56f, 4.5f, 11.0f);
  float lblW = w * 0.20f;

  for (int i = 0; i < 4; i++) {
    float ry = y + i * rowH + rowH * 0.45f;
    fill(195, 215, 235);
    textSize(ts * 0.88f);
    textAlign(LEFT, CENTER);
    text(nm[i], x, ry);

    float bx = x + lblW;
    float bwMax = w - lblW - w * 0.22f;
    float bw = max(2.0f, (vals[i] / maxV) * bwMax);

    noStroke();
    fill(30, 48, 68);
    rect(bx, ry - barH * 0.5f, bwMax, barH, 2);
    fill(cols[i]);
    rect(bx, ry - barH * 0.5f, bw, barH, 2);

    fill(242, 248, 255);
    textAlign(RIGHT, CENTER);
    textSize(ts * 0.82f);
    text(nf(pcts[i], 0, 1) + "%", x + w, ry);
  }
}

void drawBalanceDonut(float cx, float cy, float diam) {
  float a0 = -HALF_PI;
  float[] vals = { max(0.0f, valPctBP), max(0.0f, valPctCW), max(0.0f, valPctG), max(0.0f, valPctUA) };
  float total = max(0.01f, vals[0] + vals[1] + vals[2] + vals[3]);
  int[] cols = { colBP, colCW, colGas, colUA };

  noStroke();
  for (int i = 0; i < 4; i++) {
    float sweep = TWO_PI * vals[i] / total;
    if (sweep > 0.001f) {
      fill(cols[i]);
      arc(cx, cy, diam, diam, a0, a0 + sweep, PIE);
      a0 += sweep;
    }
  }
  fill(12, 18, 28);
  ellipse(cx, cy, diam * 0.56f, diam * 0.56f);

  fill(colText);
  textAlign(CENTER, CENTER);
  textSize(max(8.5f, diam * 0.145f));
  text(nf(valPctBP, 0, 1) + "%", cx, cy - diam * 0.06f);
  fill(colBP);
  textSize(max(7.0f, diam * 0.10f));
  text("EFF.", cx, cy + diam * 0.11f);
}

float drawLegendRow(float xL, float xR, float cy, float ts, float step, int sw, String lbl, String val) {
  noStroke();
  fill(sw);
  rect(xL, cy - ts * 0.34f, ts * 0.70f, ts * 0.70f, 2);
  fill(218, 230, 242);
  textAlign(LEFT, CENTER);
  textSize(ts);
  text(lbl, xL + ts * 1.02f, cy);
  fill(245, 250, 255);
  textAlign(RIGHT, CENTER);
  text(val, xR, cy);
  return cy + step;
}

void drawKV(float xL, float xR, float cy, float ts, String k, String v) {
  fill(185, 205, 224);
  textAlign(LEFT, CENTER);
  textSize(ts);
  text(k, xL, cy);
  fill(248, 252, 255);
  textAlign(RIGHT, CENTER);
  text(v, xR, cy);
}

// ============================================================================
// BOTTOM TOUCH TOOLBAR
// ============================================================================
void layoutButtons() {
  btnCount = 0;
  float pad = 8;
  float bh = constrain(height * 0.095f, 40, 56);
  float by = height - bh - pad;
  int nBtns = 9;
  float gap = 6;
  float bw = (width - pad * 2 - gap * (nBtns - 1)) / nBtns;

  String[] labels = {
    "PLAY", "VALVE 1", "LOAD -", "LOAD +", "SAMPLE", "LABELS", "ZOOM +", "ZOOM -", "PANEL"
  };
  for (int i = 0; i < nBtns; i++) {
    btns[i].x = pad + i * (bw + gap);
    btns[i].y = by;
    btns[i].w = bw;
    btns[i].h = bh;
    btns[i].id = i;
    btns[i].label = labels[i];
  }
  btnCount = nBtns;
}

void drawBottomToolbar() {
  pushStyle();
  btns[0].label = running ? "PAUSE" : "PLAY";
  btns[1].label = valve1Open ? "V1:OPEN" : "V1:SHUT";
  btns[5].label = labelsOn ? "LBL:ON" : "LBL:OFF";
  String[] pShort = { "PNL:LIVE", "PNL:CALC", "PNL:BAL", "PNL:READ", "PNL:OFF" };
  btns[8].label = pShort[panelMode];

  float ts = max(8.5f, min(btns[0].w * 0.165f, btns[0].h * 0.31f));
  textSize(ts);
  textAlign(CENTER, CENTER);

  for (int i = 0; i < btnCount; i++) {
    Btn b = btns[i];
    int bg = color(20, 32, 46, 225);
    int br = color(86, 130, 168, 175);
    if (i == 0 && running)     bg = color(24, 98, 72, 230);
    if (i == 1 && !valve1Open) bg = color(152, 68, 32, 235);
    if (i == 8)                bg = color(30, 74, 118, 235);

    fill(bg);
    stroke(br);
    strokeWeight(1.2f);
    rect(b.x, b.y, b.w, b.h, 8);

    fill(244, 248, 255);
    text(b.label, b.x + b.w * 0.5f, b.y + b.h * 0.5f);
  }
  popStyle();
}

void handleButton(int id) {
  if (id == 0) {
    running = !running;
  } else if (id == 1) {
    valve1Open = !valve1Open;
    if (!valve1Open) {
      buretteFill = 1.0f;
      buretteElapsed = 0.0f;
      testComplete = false;
    }
  } else if (id == 2) {
    applyLoadPreset(valW2 - 2.0f);
  } else if (id == 3) {
    applyLoadPreset(valW2 + 2.0f);
  } else if (id == 4) {
    applyLoadPreset(10.0f);
    rotX = -0.24f;
    rotY = -0.14f;
    zoom = 0.0f;
  } else if (id == 5) {
    labelsOn = !labelsOn;
  } else if (id == 6) {
    zoom = constrain(zoom + 65.0f, -380.0f, 320.0f);
  } else if (id == 7) {
    zoom = constrain(zoom - 65.0f, -380.0f, 320.0f);
  } else if (id == 8) {
    panelMode = (panelMode + 1) % 5;
  }
}

// ============================================================================
// ANDROID TOUCH / MOUSE HANDLERS
// ============================================================================
void mousePressed() {
  for (int i = 0; i < btnCount; i++) {
    Btn b = btns[i];
    if (mouseX >= b.x && mouseX <= b.x + b.w && mouseY >= b.y && mouseY <= b.y + b.h) {
      dragging3D = false;
      handleButton(b.id);
      return;
    }
  }
  dragging3D = true;
  lastTX = mouseX;
  lastTY = mouseY;
}

void mouseDragged() {
  if (!dragging3D) return;
  float dx = mouseX - lastTX;
  float dy = mouseY - lastTY;
  rotY += dx * 0.0085f;
  rotX = constrain(rotX - dy * 0.0075f, -1.25f, 0.45f);
  lastTX = mouseX;
  lastTY = mouseY;
}

void mouseReleased() {
  dragging3D = false;
}

// ============================================================================
// REUSABLE 3D GEOMETRY HELPERS
// ============================================================================
void drawPipe(float x1, float y1, float z1, float x2, float y2, float z2, float r) {
  PVector p1 = new PVector(x1, y1, z1);
  PVector p2 = new PVector(x2, y2, z2);
  PVector d = PVector.sub(p2, p1);
  float len = d.mag();
  if (len < 0.01f) return;

  PVector mid = PVector.add(p1, p2);
  mid.mult(0.5f);
  PVector up = new PVector(0, 1, 0);
  d.normalize();
  float dot = constrain(up.dot(d), -1.0f, 1.0f);
  float ang = acos(dot);
  PVector axis = up.cross(d);
  if (axis.magSq() < 0.0001f) {
    axis.set(1, 0, 0);
  }

  pushMatrix();
  translate(mid.x, mid.y, mid.z);
  rotate(ang, axis.x, axis.y, axis.z);
  drawCylY(r, len, 10);
  popMatrix();
}

void drawFlowParticles(float x1, float y1, float z1, float x2, float y2, float z2,
                       int count, float pr, int col, float speed) {
  pushStyle();
  noStroke();
  fill(col);
  sphereDetail(6);
  for (int i = 0; i < count; i++) {
    float t = (animPhase * speed + i / (float)count) % 1.0f;
    float px = lerp(x1, x2, t);
    float py = lerp(y1, y2, t);
    float pz = lerp(z1, z2, t);
    pushMatrix();
    translate(px, py, pz);
    sphere(pr);
    popMatrix();
  }
  popStyle();
}

void drawFuelValve(float x, float y, float z, boolean open) {
  pushMatrix();
  pushStyle();
  translate(x, y, z);
  fill(colBrass);
  noStroke();
  drawCylX(8.0f, 14.0f, 12);
  translate(0, -10, 0);
  rotateY(open ? 0.0f : HALF_PI);
  fill(open ? color(48, 200, 112) : color(228, 62, 52));
  box(18, 4, 5);
  popStyle();
  popMatrix();
}

void drawThermometer(float x, float y, float z, float level, int bulbCol) {
  pushMatrix();
  pushStyle();
  translate(x, y, z);
  fill(bulbCol);
  noStroke();
  sphereDetail(8);
  sphere(5.5f);
  float hCol = max(4.0f, level * 34.0f);
  fill(bulbCol);
  pushMatrix();
  translate(0, -3 - hCol * 0.5f, 0);
  drawCylY(1.8f, hCol, 8);
  popMatrix();
  fill(220, 238, 250, 120);
  pushMatrix();
  translate(0, -22, 0);
  drawCylY(3.0f, 40, 10);
  popMatrix();
  popStyle();
  popMatrix();
}

void drawPoppetValve(float x, float y, float z, int accentCol) {
  pushMatrix();
  pushStyle();
  translate(x, y, z);
  fill(accentCol);
  noStroke();
  pushMatrix(); translate(0, 14, 0);  drawCylY(9.0f, 3.5f, 14); popMatrix();
  fill(colSteel);
  pushMatrix(); translate(0, -12, 0); drawCylY(2.8f, 52, 10);   popMatrix();
  pushMatrix(); translate(0, -34, 0); fill(colBrass); drawCylY(7.0f, 4, 12); popMatrix();
  pushMatrix();
  translate(0, -32, 0);
  stroke(colSteel);
  strokeWeight(1.8f);
  noFill();
  drawHelixSpring(5.5f, 18.0f, 4, 24);
  popMatrix();
  popStyle();
  popMatrix();
}

void drawHelixSpring(float r, float len, int turns, int steps) {
  beginShape();
  for (int i = 0; i <= steps; i++) {
    float t = i / (float)steps;
    float a = t * turns * TWO_PI;
    vertex(cos(a) * r, t * len, sin(a) * r);
  }
  endShape();
}

void drawWheelXZ(float r, int segs) {
  beginShape();
  for (int i = 0; i <= segs; i++) {
    float a = i * TWO_PI / segs;
    vertex(cos(a) * r, 0, sin(a) * r);
  }
  endShape();
}

void drawConeDown(float r, float h, int segs) {
  beginShape(TRIANGLE_FAN);
  vertex(0, 0, 0);
  for (int i = 0; i <= segs; i++) {
    float a = i * TWO_PI / segs;
    normal(cos(a), 0.35f, sin(a));
    vertex(cos(a) * r, h, sin(a) * r);
  }
  endShape();
}

void drawCylY(float r, float h, int segs) {
  float hh = h * 0.5f;
  beginShape(QUAD_STRIP);
  for (int i = 0; i <= segs; i++) {
    float a = i * TWO_PI / segs;
    float nx = cos(a);
    float nz = sin(a);
    normal(nx, 0, nz);
    vertex(nx * r, -hh, nz * r);
    vertex(nx * r,  hh, nz * r);
  }
  endShape();

  beginShape(TRIANGLE_FAN);
  normal(0, -1, 0);
  vertex(0, -hh, 0);
  for (int i = 0; i <= segs; i++) {
    float a = i * TWO_PI / segs;
    vertex(cos(a) * r, -hh, sin(a) * r);
  }
  endShape();

  beginShape(TRIANGLE_FAN);
  normal(0, 1, 0);
  vertex(0, hh, 0);
  for (int i = segs; i >= 0; i--) {
    float a = i * TWO_PI / segs;
    vertex(cos(a) * r, hh, sin(a) * r);
  }
  endShape();
}

void drawCylX(float r, float len, int segs) {
  pushMatrix();
  rotateZ(HALF_PI);
  drawCylY(r, len, segs);
  popMatrix();
}

void drawCylZ(float r, float depth, int segs) {
  pushMatrix();
  rotateX(HALF_PI);
  drawCylY(r, depth, segs);
  popMatrix();
}

void drawCutawayCylY(float rIn, float rOut, float h, float startA, float endA, int segs) {
  float hh = h * 0.5f;
  float baseShift = -HALF_PI;
  float aStart = baseShift + startA;
  float aEnd   = baseShift + endA;

  beginShape(QUAD_STRIP);
  for (int i = 0; i <= segs; i++) {
    float a = lerp(aStart, aEnd, i / (float)segs);
    float nx = cos(a);
    float nz = sin(a);
    normal(nx, 0, nz);
    vertex(nx * rOut, -hh, nz * rOut);
    vertex(nx * rOut,  hh, nz * rOut);
  }
  endShape();

  beginShape(QUAD_STRIP);
  for (int i = 0; i <= segs; i++) {
    float a = lerp(aStart, aEnd, i / (float)segs);
    float nx = cos(a);
    float nz = sin(a);
    normal(-nx, 0, -nz);
    vertex(nx * rIn, -hh, nz * rIn);
    vertex(nx * rIn,  hh, nz * rIn);
  }
  endShape();

  beginShape(QUAD_STRIP);
  normal(0, -1, 0);
  for (int i = 0; i <= segs; i++) {
    float a = lerp(aStart, aEnd, i / (float)segs);
    vertex(cos(a) * rIn,  -hh, sin(a) * rIn);
    vertex(cos(a) * rOut, -hh, sin(a) * rOut);
  }
  endShape();

  beginShape(QUAD_STRIP);
  normal(0, 1, 0);
  for (int i = 0; i <= segs; i++) {
    float a = lerp(aStart, aEnd, i / (float)segs);
    vertex(cos(a) * rIn,  hh, sin(a) * rIn);
    vertex(cos(a) * rOut, hh, sin(a) * rOut);
  }
  endShape();

  beginShape(QUADS);
  normal(sin(aStart), 0, -cos(aStart));
  vertex(cos(aStart) * rIn,  -hh, sin(aStart) * rIn);
  vertex(cos(aStart) * rOut, -hh, sin(aStart) * rOut);
  vertex(cos(aStart) * rOut,  hh, sin(aStart) * rOut);
  vertex(cos(aStart) * rIn,   hh, sin(aStart) * rIn);
  endShape();

  beginShape(QUADS);
  normal(-sin(aEnd), 0, cos(aEnd));
  vertex(cos(aEnd) * rIn,  -hh, sin(aEnd) * rIn);
  vertex(cos(aEnd) * rOut, -hh, sin(aEnd) * rOut);
  vertex(cos(aEnd) * rOut,  hh, sin(aEnd) * rOut);
  vertex(cos(aEnd) * rIn,   hh, sin(aEnd) * rIn);
  endShape();
}

void drawRingZ(float rIn, float rOut, float depth, int segs) {
  float hd = depth * 0.5f;
  beginShape(QUAD_STRIP);
  for (int i = 0; i <= segs; i++) {
    float a = i * TWO_PI / segs;
    float nx = cos(a), ny = sin(a);
    normal(nx, ny, 0);
    vertex(nx * rOut, ny * rOut, -hd);
    vertex(nx * rOut, ny * rOut,  hd);
  }
  endShape();
  beginShape(QUAD_STRIP);
  for (int i = 0; i <= segs; i++) {
    float a = i * TWO_PI / segs;
    float nx = cos(a), ny = sin(a);
    normal(-nx, -ny, 0);
    vertex(nx * rIn, ny * rIn, -hd);
    vertex(nx * rIn, ny * rIn,  hd);
  }
  endShape();
  beginShape(QUAD_STRIP);
  normal(0, 0, 1);
  for (int i = 0; i <= segs; i++) {
    float a = i * TWO_PI / segs;
    vertex(cos(a) * rIn,  sin(a) * rIn,  hd);
    vertex(cos(a) * rOut, sin(a) * rOut, hd);
  }
  endShape();
  beginShape(QUAD_STRIP);
  normal(0, 0, -1);
  for (int i = 0; i <= segs; i++) {
    float a = i * TWO_PI / segs;
    vertex(cos(a) * rIn,  sin(a) * rIn,  -hd);
    vertex(cos(a) * rOut, sin(a) * rOut, -hd);
  }
  endShape();
}

class Btn {
  float x, y, w, h;
  int id;
  String label;
}
