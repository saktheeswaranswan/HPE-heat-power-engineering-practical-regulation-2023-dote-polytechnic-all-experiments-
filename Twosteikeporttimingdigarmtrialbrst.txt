/*
 * TWO-STROKE ENGINE - 3D PORT TIMING & MEASUREMENT LAB (ENHANCED FULL)
 * Processing Android (APDE) / Processing Java Mode - P3D
 *
 * Modes (tap SI / CI button in top header):
 *   SI PETROL : 7 events (IGN, IPO, IPC, EPO, EPC, TPO, TPC) + spark plug + skirt inlet
 *   CI DIESEL : 6 events (FVO, FVC, EPO, EPC, TPO, TPC) + fuel injector + scavenge air
 *
 * Screens (use < PREV / NEXT > buttons or tap top tabs 1-4):
 *   1/4 : 3D Cutaway Lab + 360° Timing Wheel + Event Table + Zoom Controls
 *   2/4 : Measurement Report, Error Validation, Effective Stroke & Port Durations
 *   3/4 : 4-Stage Cycle Sequence, Live Cutaway & Scrubbable Piston Depth Gauge
 *   4/4 : Interactive Slider-Crank x(θ)/Vp(θ) Curves, Calibration & Sync 3D View
 */

// ============================================================
// ENGINE GEOMETRY & CONSTANTS
// ============================================================

final float STROKE_MM = 60.0f;
final float CRANK_RADIUS = STROKE_MM * 0.5f;     // 30.0 mm
final float CONNECTING_ROD_MM = 150.0f;          // L/R = 5.0
final float PISTON_HEIGHT_MM = 52.0f;            // Tall enough for skirt inlet seal
final float PIN_BELOW_CROWN_MM = 14.0f;          // Gudgeon pin offset from crown
final float CLEARANCE_MM = 8.0f;                 // TDC clearance height
final float PIXELS_PER_MM = 1.92f;               // Stroke = 115.2 px

final int PARTICLE_CHAMBER = 30;
final int PARTICLE_TRANSFER = 16;
final int PARTICLE_EXHAUST = 10;
final int PARTICLE_COUNT = PARTICLE_CHAMBER + PARTICLE_TRANSFER + PARTICLE_EXHAUST;
final int TOTAL_SCREENS = 4;

// 0 = TDC, 180 = BDC, 360 = next TDC
boolean dieselMode = false;

// SI Petrol default timing
float ignitionDeg = 342.5f;       // 17.5° BTDC
float inletOpenDeg = 310.0f;      // 50.0° BTDC
float inletCloseDeg = 50.0f;      // 50.0° ATDC

// CI Diesel default timing
float fuelOpenDeg = 345.0f;       // 15.0° BTDC (FVO / FIS)
float fuelCloseDeg = 20.0f;       // 20.0° ATDC (FVC / FIE)

// Shared port angles (computed from port roof heights)
float exhaustOpenDeg = 137.5f;    // SI: 42.5° BBDC | CI: 60.0° BBDC
float transferOpenDeg = 145.0f;   // SI: 35.0° BBDC | CI: 42.0° BBDC

float exhaustRoofMM = 0.0f;
float transferRoofMM = 0.0f;
float inletRoofMM = 0.0f;

// SI reference timing
final float[] REF_DEG_SI = {
  342.5f, 310.0f, 50.0f, 137.5f, 222.5f, 145.0f, 215.0f
};
final String[] EVENT_NAMES_SI = {
  "IGN", "IPO", "IPC", "EPO", "EPC", "TPO", "TPC"
};
final String[] EVENT_TAGS_SI = {
  "I", "O", "C", "E", "e", "T", "t"
};
final String[] EVENT_LONG_SI = {
  "Ignition (Spark)",
  "Inlet port opens",
  "Inlet port closes",
  "Exhaust port opens",
  "Exhaust port closes",
  "Transfer port opens",
  "Transfer port closes"
};

// CI Diesel reference timing (60° exh, 42° scavenge, 15° BTDC–20° ATDC fuel inj)
final float[] REF_DEG_CI = {
  345.0f, 20.0f, 120.0f, 240.0f, 138.0f, 222.0f
};
final String[] EVENT_NAMES_CI = {
  "FVO", "FVC", "EPO", "EPC", "TPO", "TPC"
};
final String[] EVENT_TAGS_CI = {
  "F", "f", "E", "e", "T", "t"
};
final String[] EVENT_LONG_CI = {
  "Fuel injector opens",
  "Fuel injector closes",
  "Exhaust opens (EVO)",
  "Exhaust closes (EVC)",
  "Scavenge opens (SPO)",
  "Scavenge closes (SPC)"
};

final String[] SCREEN_SHORT = {
  "1:3D LAB", "2:REPORT", "3:CYCLE", "4:CURVES"
};
final String[] SCREEN_TITLES = {
  "3D CUTAWAY & TIMING WHEEL",
  "MEASUREMENT REPORT & DURATIONS",
  "4-STAGE SEQUENCE & PISTON LAB",
  "CALIBRATION & SLIDER-CRANK CURVES"
};

final String[] STAGE_TITLES_SI = {
  "1. COMPRESSION", "2. IGNITION / POWER", "3. BLOWDOWN", "4. SCAVENGING"
};
final String[] STAGE_SUBS_SI = {
  "Charge compressed + inlet open",
  "Spark fires & gas expands",
  "Exhaust opens before transfer",
  "Fresh charge sweeps exhaust out"
};
final float[] STAGE_JUMP_SI = {
  285.0f, 15.0f, 141.0f, 180.0f
};

final String[] STAGE_TITLES_CI = {
  "1. COMPRESSION", "2. INJECTION / POWER", "3. BLOWDOWN", "4. SCAVENGING"
};
final String[] STAGE_SUBS_CI = {
  "Pure air compressed to high temp",
  "Fuel spray ignites & expands",
  "Exhaust valve opens early",
  "Fresh air purges exhaust gases"
};
final float[] STAGE_JUMP_CI = {
  285.0f, 10.0f, 129.0f, 180.0f
};

final String[] BUTTON_LABELS = {
  "PAUSE", "SELECT", "TUNE -1", "TUNE +1", "< PREV",
  "CRANK -1", "CRANK +1", "MARK", "RESET", "NEXT >"
};

// ============================================================
// SIMULATION & UI STATE
// ============================================================

int currentScreen = 0;
int selectedEvent = 0;

float[] measuredSI = new float[7];
float[] measuredCI = new float[6];
boolean measurementValid = false;
float measurementTolerance = 1.0f;

float crankDeg = 0.0f;
boolean running = true;
float simulatedRPM = 30.0f;

int lastMillis = 0;
float frameDelta = 0.016f;

// Particle arrays
float[] pX = new float[PARTICLE_COUNT];
float[] pNormY = new float[PARTICLE_COUNT];
float[] pZ = new float[PARTICLE_COUNT];
float[] pPhase = new float[PARTICLE_COUNT];

// 3D camera state
float viewYaw = -0.24f;
float viewPitch = 0.04f;
float viewZoom = 1.0f;

// Touch / drag state
boolean draggingDial = false;
boolean dragging3D = false;
boolean draggingGraph = false;
boolean draggingGauge = false;
float lastPointerX = 0.0f;
float lastPointerY = 0.0f;

// Responsive layout metrics
boolean isPortrait = false;
float ui = 1.0f;
float headerH, mainY, mainH, controlsY, buttonW, buttonH, btnGap, statusH;

float modeBtnX, modeBtnY, modeBtnW, modeBtnH;
float[] tabX = new float[TOTAL_SCREENS];
float[] tabY = new float[TOTAL_SCREENS];
float[] tabW = new float[TOTAL_SCREENS];
float[] tabH = new float[TOTAL_SCREENS];

float[] buttonX = new float[10];
float[] buttonY = new float[10];

// Screen 1 geometry
float sceneX, sceneY, sceneW, sceneH;
float infoPanelX, infoPanelY, infoPanelW, infoPanelH;
float chartCX, chartCY, chartR;
float eventPanelX, eventPanelY, eventPanelW, eventRowH, eventRowsTop;

// Shared 3D zoom buttons (-, +, FIT)
float[] zoomBtnX = new float[3];
float[] zoomBtnY = new float[3];
float zoomBtnS;

// Screen 2 geometry
float s2LeftX, s2LeftY, s2LeftW, s2LeftH;
float s2TableTop, s2RowH;
float[] s2BtnX = new float[3];
float[] s2BtnY = new float[3];
float[] s2BtnW = new float[3];
float[] s2BtnH = new float[3];

// Screen 3 geometry
float[] s3StageX = new float[4];
float[] s3StageY = new float[4];
float[] s3StageW = new float[4];
float[] s3StageH = new float[4];
float s3CombX, s3CombY, s3CombW, s3CombH;
float s3MeasX, s3MeasY, s3MeasW, s3MeasH;
float s3GaugeX, s3GaugeY, s3GaugeW, s3GaugeH;

// Screen 4 geometry
float s4GraphX, s4GraphY, s4GraphW, s4GraphH;
float s4PlotX, s4PlotY, s4PlotW, s4PlotH;
float s4CalX, s4CalY, s4CalW, s4CalH;
float s4EngX, s4EngY, s4EngW, s4EngH;
float[] s4RpmX = new float[2];
float[] s4RpmY = new float[2];
float[] s4RpmW = new float[2];
float[] s4RpmH = new float[2];

// Colour palette
int colBackground, colPanel, colPanelAlt, colBorder;
int colText, colMuted;
int colIgnition, colInlet, colExhaust, colTransfer;
int colMeasured, colGood, colWarn;

// ============================================================
// PROCESSING LIFECYCLE
// ============================================================

void settings() {
  fullScreen(P3D);
}

void setup() {
  orientation(LANDSCAPE);
  frameRate(60);
  smooth(4);
  sphereDetail(7);

  textFont(createFont("SansSerif", 24));

  colBackground = color(11, 17, 26);
  colPanel = color(20, 29, 42);
  colPanelAlt = color(28, 41, 57);
  colBorder = color(76, 102, 128);
  colText = color(236, 243, 249);
  colMuted = color(148, 167, 184);

  colIgnition = color(255, 196, 62);
  colInlet = color(54, 190, 255);
  colExhaust = color(255, 104, 72);
  colTransfer = color(68, 220, 155);
  colMeasured = color(242, 222, 86);
  colGood = color(88, 224, 148);
  colWarn = color(255, 112, 82);

  clearAllMeasurements();
  applyModeTiming(false);
  initParticles();

  lastMillis = millis();
  calculateLayout();
}

void draw() {
  int now = millis();
  frameDelta = constrain((now - lastMillis) / 1000.0f, 0.001f, 0.05f);
  lastMillis = now;

  if (running) {
    crankDeg = wrap360(crankDeg + simulatedRPM * 6.0f * frameDelta);
  }

  updateGasParticles();
  calculateLayout();

  background(colBackground);

  // Render live 3D engine behind masked 2D HUD
  if (currentScreen == 0) {
    draw3DEngineInViewport(sceneX, sceneY, sceneW, sceneH, 1.0f);
  } else if (currentScreen == 3) {
    draw3DEngineInViewport(s4EngX, s4EngY, s4EngW, s4EngH, 0.96f);
  }

  drawHUD();
}

// ============================================================
// RESPONSIVE LAYOUT (ALL 4 SCREENS)
// ============================================================

void calculateLayout() {
  isPortrait = height > width;
  ui = constrain(min(width, height) / 480.0f, 0.85f, 2.35f);

  float pad = 6.0f * ui;
  headerH = isPortrait ? (64.0f * ui) : (40.0f * ui);

  btnGap = 4.0f * ui;
  buttonH = 31.0f * ui;
  statusH = 15.0f * ui;

  float controlsTotalH = buttonH * 2.0f + btnGap + statusH + pad;
  controlsY = height - controlsTotalH;

  buttonW = (width - pad * 2.0f - btnGap * 4.0f) / 5.0f;
  for (int i = 0; i < 10; i++) {
    int row = i / 5;
    int col = i % 5;
    buttonX[i] = pad + col * (buttonW + btnGap);
    buttonY[i] = controlsY + row * (buttonH + btnGap);
  }

  mainY = headerH + pad * 0.8f;
  mainH = max(120.0f, controlsY - mainY - pad);

  // Header mode toggle + 4 screen tabs
  float tGap = 3.0f * ui;
  if (isPortrait) {
    modeBtnW = 78.0f * ui;
    modeBtnH = 22.0f * ui;
    modeBtnX = width - pad - modeBtnW;
    modeBtnY = 6.0f * ui;

    float tW = (width - pad * 2.0f - tGap * (TOTAL_SCREENS - 1)) / TOTAL_SCREENS;
    float tH = 24.0f * ui;
    float tY = 34.0f * ui;
    for (int i = 0; i < TOTAL_SCREENS; i++) {
      tabX[i] = pad + i * (tW + tGap);
      tabY[i] = tY;
      tabW[i] = tW;
      tabH[i] = tH;
    }
  } else {
    float tabsTotalW = width * 0.43f;
    float tW = (tabsTotalW - tGap * (TOTAL_SCREENS - 1)) / TOTAL_SCREENS;
    float tH = headerH - 12.0f * ui;
    float tStartX = width - pad - tabsTotalW;
    for (int i = 0; i < TOTAL_SCREENS; i++) {
      tabX[i] = tStartX + i * (tW + tGap);
      tabY[i] = 6.0f * ui;
      tabW[i] = tW;
      tabH[i] = tH;
    }
    modeBtnW = 82.0f * ui;
    modeBtnH = tH;
    modeBtnX = tStartX - modeBtnW - 6.0f * ui;
    modeBtnY = 6.0f * ui;
  }

  // -------- SCREEN 1: 3D Engine + Timing Wheel + Events --------
  if (isPortrait) {
    sceneX = pad;
    sceneY = mainY;
    sceneW = width - pad * 2.0f;
    sceneH = mainH * 0.48f;

    infoPanelX = pad;
    infoPanelY = sceneY + sceneH + pad;
    infoPanelW = width - pad * 2.0f;
    infoPanelH = mainH - sceneH - pad;

    chartCX = infoPanelX + infoPanelW * 0.255f;
    chartCY = infoPanelY + infoPanelH * 0.49f;
    chartR = min(infoPanelW * 0.195f, infoPanelH * 0.34f);

    eventPanelX = infoPanelX + infoPanelW * 0.51f;
    eventPanelY = infoPanelY + 8.0f * ui;
    eventPanelW = infoPanelX + infoPanelW - eventPanelX - 8.0f * ui;
    eventRowsTop = eventPanelY + 25.0f * ui;
    eventRowH = constrain((infoPanelH - 72.0f * ui) / 7.0f, 18.0f * ui, 34.0f * ui);
  } else {
    sceneX = pad;
    sceneY = mainY;
    sceneW = width * 0.47f;
    sceneH = mainH;

    infoPanelX = sceneX + sceneW + pad;
    infoPanelY = mainY;
    infoPanelW = width - infoPanelX - pad;
    infoPanelH = mainH;

    chartCX = infoPanelX + infoPanelW * 0.275f;
    chartCY = infoPanelY + infoPanelH * 0.49f;
    chartR = min(infoPanelW * 0.205f, infoPanelH * 0.31f);

    eventPanelX = infoPanelX + infoPanelW * 0.535f;
    eventPanelY = infoPanelY + 12.0f * ui;
    eventPanelW = infoPanelX + infoPanelW - eventPanelX - 10.0f * ui;
    eventRowsTop = eventPanelY + 25.0f * ui;
    eventRowH = constrain((infoPanelH - 96.0f * ui) / 7.0f, 20.0f * ui, 38.0f * ui);
  }

  // -------- SCREEN 2: Measurement Report --------
  s2LeftX = pad;
  s2LeftY = mainY;
  s2LeftW = isPortrait ? (width - pad * 2.0f) : ((width - pad * 3.0f) * 0.60f);
  s2LeftH = isPortrait ? (mainH * 0.52f) : mainH;
  s2TableTop = s2LeftY + 43.0f * ui;
  s2RowH = (s2LeftH - (s2TableTop - s2LeftY) - 22.0f * ui) / max(1, eventCount());

  float s2BtnTotalW = isPortrait ? (width - pad * 4.0f) : (width - s2LeftW - pad * 5.0f);
  float s2Gap = 5.0f * ui;
  float s2W = (s2BtnTotalW - s2Gap * 2.0f) / 3.0f;
  float s2H = 26.0f * ui;
  float s2StartX = isPortrait ? (pad * 2.0f) : (s2LeftX + s2LeftW + pad * 2.0f);
  float s2Y = mainY + mainH - s2H - 10.0f * ui;
  for (int i = 0; i < 3; i++) {
    s2BtnX[i] = s2StartX + i * (s2W + s2Gap);
    s2BtnY[i] = s2Y;
    s2BtnW[i] = s2W;
    s2BtnH[i] = s2H;
  }

  // -------- SCREEN 3: 4-Stage Cards + Cutaway + Depth Gauge --------
  float stageRowH = isPortrait ? (mainH * 0.23f) : (mainH * 0.25f);
  float sGap = 5.0f * ui;
  if (isPortrait) {
    float cardW = (width - pad * 2.0f - sGap) * 0.5f;
    float cardH = (stageRowH - sGap) * 0.5f;
    for (int i = 0; i < 4; i++) {
      s3StageX[i] = pad + (i % 2) * (cardW + sGap);
      s3StageY[i] = mainY + (i / 2) * (cardH + sGap);
      s3StageW[i] = cardW;
      s3StageH[i] = cardH;
    }
    float remY = mainY + stageRowH + pad;
    float remH = mainH - stageRowH - pad;
    s3CombX = pad;
    s3CombY = remY;
    s3CombW = width - pad * 2.0f;
    s3CombH = remH * 0.54f;

    s3MeasX = pad;
    s3MeasY = s3CombY + s3CombH + pad;
    s3MeasW = width - pad * 2.0f;
    s3MeasH = remH - s3CombH - pad;
  } else {
    float cardW = (width - pad * 2.0f - sGap * 3.0f) / 4.0f;
    for (int i = 0; i < 4; i++) {
      s3StageX[i] = pad + i * (cardW + sGap);
      s3StageY[i] = mainY;
      s3StageW[i] = cardW;
      s3StageH[i] = stageRowH;
    }
    float remY = mainY + stageRowH + pad;
    float remH = mainH - stageRowH - pad;
    s3CombX = pad;
    s3CombY = remY;
    s3CombW = (width - pad * 3.0f) * 0.50f;
    s3CombH = remH;

    s3MeasX = s3CombX + s3CombW + pad;
    s3MeasY = remY;
    s3MeasW = width - s3MeasX - pad;
    s3MeasH = remH;
  }

  s3GaugeX = s3MeasX + 18.0f * ui;
  s3GaugeY = s3MeasY + 36.0f * ui;
  s3GaugeW = 28.0f * ui;
  s3GaugeH = max(50.0f * ui, s3MeasH - 60.0f * ui);

  // -------- SCREEN 4: Curves + Calibration + Sync 3D --------
  if (isPortrait) {
    s4GraphX = pad;
    s4GraphY = mainY;
    s4GraphW = width - pad * 2.0f;
    s4GraphH = mainH * 0.37f;

    s4CalX = pad;
    s4CalY = s4GraphY + s4GraphH + pad;
    s4CalW = width - pad * 2.0f;
    s4CalH = mainH * 0.28f;

    s4EngX = pad;
    s4EngY = s4CalY + s4CalH + pad;
    s4EngW = width - pad * 2.0f;
    s4EngH = mainY + mainH - s4EngY;
  } else {
    float leftW = (width - pad * 3.0f) * 0.62f;
    s4GraphX = pad;
    s4GraphY = mainY;
    s4GraphW = leftW;
    s4GraphH = mainH * 0.58f;

    s4CalX = pad;
    s4CalY = s4GraphY + s4GraphH + pad;
    s4CalW = leftW;
    s4CalH = mainH - s4GraphH - pad;

    s4EngX = pad * 2.0f + leftW;
    s4EngY = mainY;
    s4EngW = width - s4EngX - pad;
    s4EngH = mainH;
  }

  s4PlotX = s4GraphX + 36.0f * ui;
  s4PlotY = s4GraphY + 26.0f * ui;
  s4PlotW = max(60.0f, s4GraphW - 76.0f * ui);
  s4PlotH = max(40.0f, s4GraphH - 52.0f * ui);

  float rpmBtnW = 58.0f * ui;
  float rpmBtnH = 24.0f * ui;
  s4RpmX[1] = s4CalX + s4CalW - rpmBtnW - 10.0f * ui;
  s4RpmX[0] = s4RpmX[1] - rpmBtnW - 6.0f * ui;
  s4RpmY[0] = s4CalY + 8.0f * ui;
  s4RpmY[1] = s4CalY + 8.0f * ui;
  s4RpmW[0] = rpmBtnW;
  s4RpmW[1] = rpmBtnW;
  s4RpmH[0] = rpmBtnH;
  s4RpmH[1] = rpmBtnH;

  // 3D viewport zoom buttons (position matches whichever 3D screen is active)
  float vx = (currentScreen == 3) ? s4EngX : sceneX;
  float vy = (currentScreen == 3) ? s4EngY : sceneY;
  float vw = (currentScreen == 3) ? s4EngW : sceneW;
  float vh = (currentScreen == 3) ? s4EngH : sceneH;
  zoomBtnS = 24.0f * ui;
  float zGap = 4.0f * ui;
  float zY = vy + vh - zoomBtnS - 24.0f * ui;
  float zRight = vx + vw - 8.0f * ui;
  for (int i = 2; i >= 0; i--) {
    zoomBtnX[i] = zRight - zoomBtnS * (3 - i) - zGap * (2 - i);
    zoomBtnY[i] = zY;
  }
}

// ============================================================
// 3D ENGINE VIEWPORT (WITH SMOOTH NORMALS & CUTAWAY ORDER)
// ============================================================

void draw3DEngineInViewport(float vx, float vy, float vw, float vh, float fitBoost) {
  float camZ = (height * 0.5f) / tan(PI / 6.0f);
  hint(ENABLE_DEPTH_TEST);
  camera();
  perspective(PI / 3.0f, (float) width / (float) height, camZ * 0.08f, camZ * 10.0f);

  lights();
  ambientLight(82, 92, 108);
  directionalLight(228, 234, 244, -0.42f, 0.55f, -0.95f);
  directionalLight(105, 130, 160, 0.65f, -0.35f, -0.50f);
  pointLight(85, 168, 235, vx + vw * 0.70f, vy + vh * 0.25f, 260);

  float fitScale = min(vw / 315.0f, vh / 595.0f) * fitBoost * viewZoom;
  fitScale = constrain(fitScale, 0.26f, 1.85f);

  pushMatrix();
  translate(vx + vw * 0.50f, vy + vh * 0.515f, 0);
  scale(fitScale);
  rotateX(viewPitch);
  rotateY(viewYaw);

  // Derived pixel geometry
  final float crankCenterY = 175.0f;
  final float crankR = CRANK_RADIUS * PIXELS_PER_MM;          // 57.6 px
  final float rodL = CONNECTING_ROD_MM * PIXELS_PER_MM;       // 288.0 px
  final float pinOffset = PIN_BELOW_CROWN_MM * PIXELS_PER_MM; // 26.88 px
  final float pistonH = PISTON_HEIGHT_MM * PIXELS_PER_MM;     // 99.84 px
  final float clearPx = CLEARANCE_MM * PIXELS_PER_MM;         // 15.36 px
  final float boreR = 54.0f;
  final float wallR = 60.0f;
  final float cylBottomY = 98.0f;

  final float tdcPinY = crankCenterY - crankR - rodL;         // -170.6
  final float tdcCrownY = tdcPinY - pinOffset;                // -197.48
  final float bdcCrownY = tdcCrownY + STROKE_MM * PIXELS_PER_MM; // -82.28
  final float headBottomY = tdcCrownY - clearPx;              // -212.84
  final float headTopY = headBottomY - 22.0f;                 // -234.84

  final float pistonTop = tdcCrownY + pistonTravelPixels(crankDeg, crankR, rodL);
  final float pistonPinY = pistonTop + pinOffset;
  final float theta = radians(crankDeg);
  final float crankPinX = crankR * sin(theta);
  final float crankPinY = crankCenterY - crankR * cos(theta);

  boolean exhOpen = isExhaustOpen(crankDeg);
  boolean trOpen = isTransferOpen(crankDeg);
  boolean inOpen = !dieselMode && isInletOpen(crankDeg);
  boolean sparkNow = !dieselMode && angularDistance(crankDeg, ignitionDeg) < 4.5f;
  boolean sprayNow = dieselMode && isFuelOpen(crankDeg);

  float exhRoofY = tdcCrownY + pistonTravelPixels(exhaustOpenDeg, crankR, rodL);
  float trRoofY = tdcCrownY + pistonTravelPixels(transferOpenDeg, crankR, rodL);
  float exhPortH = max(8.0f, bdcCrownY - exhRoofY);
  float trPortH = max(8.0f, bdcCrownY - trRoofY);

  float inletRoofY = tdcCrownY + inletRoofMM * PIXELS_PER_MM;
  float inletPortH = 22.0f;

  // ----------------------------------------------------------
  // 1. OPAQUE BACK STRUCTURES (FLYHEEL, BACK SHELL, DUCTS)
  // ----------------------------------------------------------

  // Rotating flywheel / degree wheel behind crankcase
  drawFlywheel3D(0, crankCenterY, -54.0f, 88.0f, theta);

  // Crankcase back wall + hollow cutaway drum (open facing +Z)
  drawCylinderZ(0, crankCenterY, -40.0f, 83.0f, 6.0f, 32, color(56, 70, 88));
  drawOpenShellZ(0, crankCenterY, -34.0f, 83.0f, 66.0f, 32, color(72, 88, 108), PI, TWO_PI);

  // Base mounting bracket
  drawBox3D(0, crankCenterY + 88.0f, -6.0f, 150.0f, 10.0f, 52.0f, color(88, 104, 122));

  // Rear opaque half of cylinder liner + cooling fins
  drawHalfCylinderY(0, headBottomY, 0, wallR, cylBottomY - headBottomY, 28, color(78, 94, 114), PI, TWO_PI);
  for (int i = 0; i < 6; i++) {
    float fy = headBottomY + 12.0f + i * 24.0f;
    drawHalfCylinderY(0, fy, 0, wallR + 14.0f - i * 0.6f, 4.0f, 24, color(104, 120, 140), PI, TWO_PI);
  }

  // Solid cylinder head + fins + head bolts
  drawCylinderY(0, headTopY, 0, 66.0f, 22.0f, 32, color(106, 121, 140));
  for (int i = 0; i < 3; i++) {
    drawCylinderY(0, headTopY - 4.0f - i * 7.5f, 0, 62.0f - i * 4.5f, 3.2f, 28, color(118, 134, 154));
  }
  for (int i = 0; i < 4; i++) {
    float ba = PI * 0.25f + i * HALF_PI;
    drawCylinderY(cos(ba) * 52.0f, headTopY - 8.0f, sin(ba) * 52.0f, 4.5f, 8.0f, 10, color(198, 206, 214));
  }

  // Top head fixture: Spark Plug (SI) or Fuel Injector (CI)
  if (!dieselMode) {
    drawCylinderY(0, headTopY - 38.0f, 0, 8.0f, 28.0f, 16, color(226, 228, 224));
    drawCylinderY(0, headTopY - 32.0f, 0, 9.5f, 3.0f, 16, color(195, 200, 204));
    drawCylinderY(0, headTopY - 25.0f, 0, 9.5f, 3.0f, 16, color(195, 200, 204));
    drawCylinderY(0, headTopY - 12.0f, 0, 11.0f, 12.0f, 6, color(178, 186, 194));
    drawCylinderY(0, headBottomY, 0, 2.2f, 10.0f, 8, color(230, 195, 92));
  } else {
    drawCylinderY(0, headTopY - 44.0f, 0, 10.5f, 34.0f, 14, color(136, 148, 162));
    drawCylinderY(0, headTopY - 48.0f, 0, 7.0f, 8.0f, 6, color(214, 178, 86));
    drawCylinderY(0, headTopY - 12.0f, 0, 12.5f, 12.0f, 6, color(196, 172, 92));
    drawCylinderY(0, headBottomY, 0, 3.2f, 9.0f, 8, color(218, 180, 82));
  }

  // Transfer / Scavenge duct (left side connecting crankcase to upper cylinder)
  int trDuctCol = trOpen ? color(52, 206, 148, 225) : color(64, 82, 98);
  drawBox3D(-76.0f, (trRoofY + 122.0f) * 0.5f, 0, 18.0f, 122.0f - trRoofY, 26.0f, trDuctCol);
  drawBox3D(-63.0f, trRoofY + trPortH * 0.5f, 0, 24.0f, trPortH, 28.0f, trOpen ? colTransfer : color(52, 66, 80));
  drawBox3D(-66.0f, 120.0f, 0, 32.0f, 20.0f, 28.0f, trOpen ? colTransfer : color(52, 66, 80));

  // Exhaust manifold stub (right upper side)
  drawBox3D(74.0f, exhRoofY + exhPortH * 0.5f, 0, 40.0f, exhPortH, 28.0f, exhOpen ? colExhaust : color(76, 62, 60));
  drawBox3D(95.0f, exhRoofY + exhPortH * 0.5f, 0, 6.0f, exhPortH + 14.0f, 40.0f, color(118, 130, 144));

  // Inlet port stub (SI mode: lower right, piston-skirt controlled)
  if (!dieselMode) {
    drawBox3D(74.0f, inletRoofY + inletPortH * 0.5f, 0, 40.0f, inletPortH, 26.0f, inOpen ? colInlet : color(58, 72, 86));
    drawBox3D(95.0f, inletRoofY + inletPortH * 0.5f, 0, 6.0f, inletPortH + 12.0f, 36.0f, color(118, 130, 144));
  }

  // ----------------------------------------------------------
  // 2. MOVING INTERNALS (CRANK, ROD, PISTON)
  // ----------------------------------------------------------

  // Main crank shaft
  drawCylinderZ(0, crankCenterY, -56.0f, 13.0f, 84.0f, 18, color(152, 164, 178));

  // Rotating crank web & counterweight
  pushMatrix();
  translate(0, crankCenterY, -14.0f);
  rotateZ(theta);
  noStroke();
  fill(116, 130, 148);
  beginShape();
  vertex(-20, -crankR, 0);
  vertex(20, -crankR, 0);
  vertex(34, crankR * 0.55f, 0);
  vertex(18, crankR * 0.72f, 0);
  vertex(-18, crankR * 0.72f, 0);
  vertex(-34, crankR * 0.55f, 0);
  endShape(CLOSE);
  drawBox3D(0, -crankR * 0.08f, -6.0f, 38.0f, crankR * 1.48f, 12.0f, color(104, 118, 136));
  drawBox3D(0, crankR * 0.42f, -6.0f, 58.0f, 24.0f, 14.0f, color(88, 102, 120));
  popMatrix();

  // Connecting rod (exact angle from piston pin to crank pin)
  float rodDx = crankPinX;
  float rodDy = crankPinY - pistonPinY;
  float rodAng = -atan2(rodDx, rodDy);
  pushMatrix();
  translate(0, pistonPinY, 2.0f);
  rotateZ(rodAng);
  noStroke();
  fill(188, 198, 210);
  beginShape();
  vertex(-7.5f, 0, 5.0f);
  vertex(7.5f, 0, 5.0f);
  vertex(11.5f, rodL, 5.0f);
  vertex(-11.5f, rodL, 5.0f);
  endShape(CLOSE);
  drawBox3D(0, rodL * 0.5f, 0, 16.0f, rodL - 10.0f, 9.0f, color(184, 194, 206));
  popMatrix();

  // Big-end brass crankpin
  drawCylinderZ(crankPinX, crankPinY, -22.0f, 12.0f, 34.0f, 18, color(218, 178, 82));

  // Skirted Piston + Rings + Gudgeon Pin + Crown Shape
  drawCylinderY(0, pistonTop, 0, boreR - 2.0f, pistonH, 30, color(178, 188, 200));
  drawPistonRings3D(pistonTop, boreR - 1.5f);
  drawCylinderZ(0, pistonPinY, -22.0f, 7.5f, 44.0f, 14, color(220, 186, 98));
  if (!dieselMode) {
    drawPistonDeflector(pistonTop);
  } else {
    drawCylinderY(0, pistonTop - 3.0f, 0, boreR - 14.0f, 3.0f, 20, color(145, 155, 166));
  }

  // Front cutaway port indicators flush on liner face
  drawPortWindow3D(35.0f, exhRoofY, 52.0f, exhPortH, exhOpen, colExhaust);
  drawPortWindow3D(-35.0f, trRoofY, 52.0f, trPortH, trOpen, colTransfer);
  if (!dieselMode) {
    drawPortWindow3D(35.0f, inletRoofY, 52.0f, inletPortH, inOpen, colInlet);
  }

  // ----------------------------------------------------------
  // 3. COMBUSTION / SPRAY EFFECTS & GAS FLOW PARTICLES
  // ----------------------------------------------------------

  if (sparkNow) {
    pushMatrix();
    translate(0, headBottomY + 12.0f, 10.0f);
    noStroke();
    fill(255, 240, 118, 235);
    sphere(10.0f);
    stroke(255, 208, 70, 235);
    strokeWeight(2.4f);
    for (int i = 0; i < 8; i++) {
      float a = TWO_PI * i / 8.0f + frameCount * 0.25f;
      line(0, 0, 0, cos(a) * 22.0f, sin(a) * 22.0f, 0);
    }
    popMatrix();
  }

  if (sprayNow) {
    // High-pressure atomized diesel spray cone
    pushMatrix();
    translate(0, headBottomY + 8.0f, 6.0f);
    noStroke();
    fill(255, 214, 72, 175);
    beginShape(TRIANGLES);
    for (int i = -2; i <= 2; i++) {
      float ang = i * 0.24f;
      vertex(0, 0, 0);
      vertex(sin(ang - 0.08f) * 34.0f, cos(ang - 0.08f) * 24.0f, 4.0f);
      vertex(sin(ang + 0.08f) * 34.0f, cos(ang + 0.08f) * 24.0f, -4.0f);
    }
    endShape();
    popMatrix();
  }

  drawGasParticles3D(headBottomY, pistonTop, exhRoofY, exhPortH, trRoofY, trPortH, exhOpen, trOpen);

  // 3D Flow Arrows when ports are active
  if (exhOpen) {
    drawArrow3D(new PVector(56, exhRoofY + exhPortH * 0.5f, 16), new PVector(122, exhRoofY + exhPortH * 0.5f, 16), colExhaust);
  }
  if (trOpen) {
    drawArrow3D(new PVector(-76, 86, 16), new PVector(-76, trRoofY - 12, 16), colTransfer);
    drawArrow3D(new PVector(-64, trRoofY + 6, 16), new PVector(-22, trRoofY - 40, 16), colTransfer);
  }
  if (inOpen) {
    drawArrow3D(new PVector(124, inletRoofY + inletPortH * 0.5f, 16), new PVector(62, inletRoofY + inletPortH * 0.5f, 16), colInlet);
  }

  // ----------------------------------------------------------
  // 4. TRANSLUCENT FRONT GLASS CUTAWAY SHELL (DEPTH MASK OFF)
  // ----------------------------------------------------------
  hint(DISABLE_DEPTH_MASK);
  drawHalfCylinderY(0, headBottomY, 0, wallR, cylBottomY - headBottomY, 28, color(90, 188, 224, 34), 0, PI);
  drawCylinderRingsY(0, headBottomY, 0, wallR, cylBottomY - headBottomY, color(145, 212, 232, 85));
  drawOpenShellZ(0, crankCenterY, -34.0f, 83.0f, 66.0f, 28, color(105, 162, 200, 32), 0, PI);
  drawRingZ(0, crankCenterY, 32.0f, 83.0f, color(155, 198, 226, 108));
  hint(ENABLE_DEPTH_MASK);

  // ----------------------------------------------------------
  // 5. CRISP BILLBOARDED 3D LABELS (ALWAYS ON TOP)
  // ----------------------------------------------------------
  hint(DISABLE_DEPTH_TEST);
  noLights();
  float lblSize = constrain(11.5f / max(0.55f, fitScale), 9.0f, 16.0f);
  draw3DLabel(dieselMode ? "INJECTOR" : "SPARK PLUG", 0, headTopY - 56.0f, 12.0f, colIgnition, lblSize);
  draw3DLabel("EXHAUST", 104.0f, exhRoofY - 12.0f, 34.0f, colExhaust, lblSize);
  draw3DLabel(dieselMode ? "SCAVENGE" : "TRANSFER", -98.0f, trRoofY - 14.0f, 34.0f, colTransfer, lblSize);
  if (!dieselMode) {
    draw3DLabel("INLET", 104.0f, inletRoofY + inletPortH + 14.0f, 34.0f, colInlet, lblSize);
  } else {
    draw3DLabel("AIR IN", -82.0f, 146.0f, 34.0f, colInlet, lblSize);
  }
  hint(ENABLE_DEPTH_TEST);

  popMatrix();
}

// ============================================================
// 3D PRIMITIVES (SMOOTH NORMALS)
// ============================================================

void drawCylinderY(float x, float yTop, float z, float radius, float h, int sides, int c) {
  drawHalfCylinderY(x, yTop, z, radius, h, sides, c, 0, TWO_PI);
  pushMatrix();
  translate(x, yTop, z);
  noStroke();
  fill(c);
  beginShape(TRIANGLE_FAN);
  normal(0, -1, 0);
  vertex(0, 0, 0);
  for (int i = 0; i <= sides; i++) {
    float a = TWO_PI * i / (float) sides;
    vertex(cos(a) * radius, 0, sin(a) * radius);
  }
  endShape();
  beginShape(TRIANGLE_FAN);
  normal(0, 1, 0);
  vertex(0, h, 0);
  for (int i = 0; i <= sides; i++) {
    float a = -TWO_PI * i / (float) sides;
    vertex(cos(a) * radius, h, sin(a) * radius);
  }
  endShape();
  popMatrix();
}

void drawHalfCylinderY(float x, float yTop, float z, float radius, float h, int sides, int c, float aStart, float aEnd) {
  pushMatrix();
  translate(x, yTop, z);
  noStroke();
  fill(c);
  beginShape(QUAD_STRIP);
  for (int i = 0; i <= sides; i++) {
    float a = lerp(aStart, aEnd, i / (float) sides);
    float ca = cos(a);
    float sa = sin(a);
    normal(ca, 0, sa);
    vertex(ca * radius, 0, sa * radius);
    vertex(ca * radius, h, sa * radius);
  }
  endShape();
  popMatrix();
}

void drawCylinderZ(float x, float y, float zStart, float radius, float depth, int sides, int c) {
  pushMatrix();
  translate(x, y, zStart);
  noStroke();
  fill(c);
  beginShape(QUAD_STRIP);
  for (int i = 0; i <= sides; i++) {
    float a = TWO_PI * i / (float) sides;
    float ca = cos(a);
    float sa = sin(a);
    normal(ca, sa, 0);
    vertex(ca * radius, sa * radius, 0);
    vertex(ca * radius, sa * radius, depth);
  }
  endShape();

  beginShape(TRIANGLE_FAN);
  normal(0, 0, -1);
  vertex(0, 0, 0);
  for (int i = 0; i <= sides; i++) {
    float a = -TWO_PI * i / (float) sides;
    vertex(cos(a) * radius, sin(a) * radius, 0);
  }
  endShape();

  beginShape(TRIANGLE_FAN);
  normal(0, 0, 1);
  vertex(0, 0, depth);
  for (int i = 0; i <= sides; i++) {
    float a = TWO_PI * i / (float) sides;
    vertex(cos(a) * radius, sin(a) * radius, depth);
  }
  endShape();
  popMatrix();
}

void drawOpenShellZ(float x, float y, float zStart, float radius, float depth, int sides, int c, float aStart, float aEnd) {
  pushMatrix();
  translate(x, y, zStart);
  noStroke();
  fill(c);
  beginShape(QUAD_STRIP);
  for (int i = 0; i <= sides; i++) {
    float a = lerp(aStart, aEnd, i / (float) sides);
    float ca = cos(a);
    float sa = sin(a);
    normal(ca, sa, 0);
    vertex(ca * radius, sa * radius, 0);
    vertex(ca * radius, sa * radius, depth);
  }
  endShape();
  popMatrix();
}

void drawRingZ(float x, float y, float z, float radius, int c) {
  noFill();
  stroke(c);
  strokeWeight(1.8f);
  pushMatrix();
  translate(x, y, z);
  ellipse(0, 0, radius * 2, radius * 2);
  popMatrix();
}

void drawCylinderRingsY(float x, float yTop, float z, float radius, float h, int c) {
  noFill();
  stroke(c);
  strokeWeight(1.3f);
  for (int i = 0; i <= 5; i++) {
    pushMatrix();
    translate(x, yTop + (h / 5.0f) * i, z);
    rotateX(HALF_PI);
    ellipse(0, 0, radius * 2, radius * 2);
    popMatrix();
  }
}

void drawFlywheel3D(float x, float y, float z, float r, float theta) {
  pushMatrix();
  translate(x, y, z);
  rotateZ(theta);
  drawCylinderZ(0, 0, -6, r, 10, 32, color(62, 74, 90));
  drawRingZ(0, 0, 5, r - 6, color(120, 140, 162));
  strokeWeight(1.6f);
  for (int deg = 0; deg < 360; deg += 15) {
    float a = radians(deg) - HALF_PI;
    float inR = (deg % 90 == 0) ? r - 18 : r - 9;
    stroke(deg == 0 ? colExhaust : (deg == 180 ? colInlet : color(160, 180, 198)));
    line(cos(a) * inR, sin(a) * inR, 5.2f, cos(a) * (r - 2), sin(a) * (r - 2), 5.2f);
  }
  popMatrix();
}

void drawPistonRings3D(float pistonTop, float r) {
  noFill();
  strokeWeight(2.3f);
  for (int i = 0; i < 3; i++) {
    stroke(i == 2 ? color(92, 102, 114) : color(52, 60, 70));
    pushMatrix();
    translate(0, pistonTop + 7 + i * 8, 0);
    rotateX(HALF_PI);
    ellipse(0, 0, r * 2, r * 2);
    popMatrix();
  }
}

void drawPistonDeflector(float pistonTop) {
  pushMatrix();
  translate(0, pistonTop + 1, 0);
  noStroke();
  fill(204, 212, 222);
  beginShape(TRIANGLES);
  normal(-0.4f, -0.8f, 0.3f);
  vertex(-28, 0, -14);
  vertex(22, 0, -14);
  vertex(-10, -15, 16);
  vertex(-28, 0, -14);
  vertex(-10, -15, 16);
  vertex(-30, -8, 14);
  endShape();
  popMatrix();
}

void drawPortWindow3D(float x, float roofY, float z, float h, boolean open, int portCol) {
  pushMatrix();
  translate(x, roofY + h * 0.5f, z);
  noStroke();
  fill(open ? red(portCol) : 30, open ? green(portCol) : 38, open ? blue(portCol) : 48, 228);
  box(20, h, 6);
  stroke(open ? portCol : color(118, 134, 150));
  strokeWeight(1.4f);
  noFill();
  box(22, h + 2, 7);
  popMatrix();
}

void drawBox3D(float x, float y, float z, float w, float h, float d, int c) {
  pushMatrix();
  translate(x, y, z);
  noStroke();
  fill(c);
  box(w, h, d);
  popMatrix();
}

void drawArrow3D(PVector from, PVector to, int c) {
  stroke(c);
  strokeWeight(2.5f);
  line(from.x, from.y, from.z, to.x, to.y, to.z);
  PVector d = PVector.sub(to, from);
  if (d.mag() < 0.001f) return;
  d.normalize();
  PVector side = new PVector(-d.y, d.x, 0);
  if (side.mag() < 0.01f) side = new PVector(1, 0, 0);
  side.normalize();
  PVector back = PVector.sub(to, PVector.mult(d, 9));
  PVector wA = PVector.add(back, PVector.mult(side, 4.5f));
  PVector wB = PVector.sub(back, PVector.mult(side, 4.5f));
  line(to.x, to.y, to.z, wA.x, wA.y, wA.z);
  line(to.x, to.y, to.z, wB.x, wB.y, wB.z);
}

void draw3DLabel(String label, float x, float y, float z, int c, float sz) {
  pushMatrix();
  translate(x, y, z);
  rotateY(-viewYaw);
  rotateX(-viewPitch);
  textSize(sz);
  float tw = textWidth(label) + 8.0f;
  noStroke();
  fill(12, 18, 28, 215);
  rectMode(CENTER);
  rect(0, 0, tw, sz + 6.0f, 4.0f);
  rectMode(CORNER);
  fill(c);
  textAlign(CENTER, CENTER);
  text(label, 0, 0);
  popMatrix();
}

// ============================================================
// PHYSICAL GAS PARTICLE SYSTEM
// ============================================================

void initParticles() {
  for (int i = 0; i < PARTICLE_COUNT; i++) {
    pX[i] = random(-36, 36);
    pNormY[i] = random(0.08f, 0.92f);
    pZ[i] = random(-26, 26);
    pPhase[i] = random(TWO_PI);
  }
}

void updateGasParticles() {
  boolean exhOpen = isExhaustOpen(crankDeg);
  boolean trOpen = isTransferOpen(crankDeg);
  float spd = (running ? max(0.35f, simulatedRPM / 30.0f) : 0.45f) * frameDelta;

  for (int i = 0; i < PARTICLE_COUNT; i++) {
    if (i < PARTICLE_CHAMBER) {
      // Swirl inside combustion chamber
      pX[i] += sin(frameCount * 0.045f + pPhase[i]) * 26.0f * spd;
      pNormY[i] += cos(frameCount * 0.035f + pPhase[i]) * 0.45f * spd;
      if (trOpen) {
        pX[i] += 28.0f * spd;
      } else if (exhOpen) {
        pX[i] += 22.0f * spd;
      }
      if (pX[i] > 42 || pX[i] < -42) pX[i] = trOpen ? -38 : random(-32, 32);
      pNormY[i] = constrain(pNormY[i], 0.06f, 0.94f);
    } else if (i < PARTICLE_CHAMBER + PARTICLE_TRANSFER) {
      // Rising transfer duct / crankcase swirl
      pNormY[i] -= (trOpen ? 1.85f : 0.25f) * spd;
      if (pNormY[i] < 0.0f) pNormY[i] = 1.0f;
    } else {
      // Exhaust manifold stream
      pNormY[i] += (exhOpen ? 2.4f : 0.15f) * spd;
      if (pNormY[i] > 1.0f) pNormY[i] = 0.0f;
    }
  }
}

void drawGasParticles3D(float headBottomY, float pistonTop, float exhRoofY, float exhH, float trRoofY, float trH, boolean exhOpen, boolean trOpen) {
  noStroke();
  float chH = max(6.0f, pistonTop - headBottomY - 6.0f);

  // Chamber charge particles (physically compressed & expanded!)
  int chCol;
  if (trOpen) chCol = color(76, 232, 166, 215);
  else if (exhOpen) chCol = color(255, 118, 72, 200);
  else if (isPowerOrIgnition(crankDeg)) chCol = color(255, 198, 65, 215);
  else chCol = color(68, 192, 255, 185);

  fill(chCol);
  for (int i = 0; i < PARTICLE_CHAMBER; i++) {
    float gy = headBottomY + 4.0f + pNormY[i] * chH;
    pushMatrix();
    translate(pX[i], gy, pZ[i]);
    sphere(2.6f);
    popMatrix();
  }

  // Transfer duct particles
  if (trOpen) {
    fill(68, 224, 158, 210);
    for (int i = PARTICLE_CHAMBER; i < PARTICLE_CHAMBER + PARTICLE_TRANSFER; i++) {
      float t = pNormY[i];
      float tx = lerp(-76.0f, -66.0f, sin(t * PI) * 0.4f);
      float ty = lerp(trRoofY + 6.0f, 122.0f, t);
      float tz = sin(pPhase[i]) * 8.0f;
      pushMatrix();
      translate(tx, ty, tz);
      sphere(2.5f);
      popMatrix();
    }
  }

  // Exhaust outflow plume
  if (exhOpen) {
    fill(255, 112, 72, 205);
    for (int i = PARTICLE_CHAMBER + PARTICLE_TRANSFER; i < PARTICLE_COUNT; i++) {
      float t = pNormY[i];
      float ex = lerp(56.0f, 124.0f, t);
      float ey = exhRoofY + exhH * 0.5f + sin(pPhase[i] + t * 5.0f) * 6.0f;
      float ez = cos(pPhase[i]) * 8.0f;
      pushMatrix();
      translate(ex, ey, ez);
      sphere(2.8f);
      popMatrix();
    }
  }
}

// ============================================================
// MAIN 2D HUD SHELL & VIEWPORT MASKING
// ============================================================

void drawHUD() {
  float camZ = (height * 0.5f) / tan(PI / 6.0f);
  hint(DISABLE_DEPTH_TEST);
  noLights();
  camera();
  perspective(PI / 3.0f, (float) width / (float) height, camZ * 0.1f, camZ * 10.0f);

  // Clean GPU-safe viewport masking around 3D regions
  if (currentScreen == 0) {
    maskOutsideRect(sceneX, sceneY, sceneW, sceneH);
  } else if (currentScreen == 3) {
    maskOutsideRect(s4EngX, s4EngY, s4EngW, s4EngH);
  }

  drawHeader();

  if (currentScreen == 0) {
    drawScreen1Lab();
  } else if (currentScreen == 1) {
    drawScreen2Report();
  } else if (currentScreen == 2) {
    drawScreen3Sequence();
  } else {
    drawScreen4FullCalibration();
  }

  drawControls();
  drawStatusLine();

  hint(ENABLE_DEPTH_TEST);
}

void maskOutsideRect(float vx, float vy, float vw, float vh) {
  noStroke();
  fill(colBackground);
  rect(0, 0, width, vy);
  rect(0, vy + vh, width, height - (vy + vh));
  rect(0, vy, vx, vh);
  rect(vx + vw, vy, width - (vx + vw), vh);
}

void drawHeader() {
  noStroke();
  fill(17, 25, 37);
  rect(0, 0, width, headerH);
  stroke(52, 74, 96);
  strokeWeight(1.0f);
  line(0, headerH, width, headerH);

  fill(colText);
  textAlign(LEFT, CENTER);
  textSize(max(10, 11.8f * ui));
  text(dieselMode ? "2-STROKE CI DIESEL LAB" : "2-STROKE SI PETROL LAB", 8.0f * ui, isPortrait ? 13.0f * ui : headerH * 0.36f);

  fill(colMuted);
  textSize(max(7, 8.0f * ui));
  text(SCREEN_TITLES[currentScreen], 8.0f * ui, isPortrait ? 25.0f * ui : headerH * 0.74f);

  // SI / CI Mode Toggle Button
  fill(dieselMode ? color(92, 68, 28) : color(26, 72, 108));
  stroke(dieselMode ? colIgnition : colInlet);
  strokeWeight(1.3f);
  rect(modeBtnX, modeBtnY, modeBtnW, modeBtnH, 5.0f * ui);
  fill(colText);
  textAlign(CENTER, CENTER);
  textSize(max(7, 8.2f * ui));
  text(dieselMode ? "MODE: CI" : "MODE: SI", modeBtnX + modeBtnW * 0.5f, modeBtnY + modeBtnH * 0.5f);

  // 4 Screen tabs
  for (int i = 0; i < TOTAL_SCREENS; i++) {
    boolean active = (i == currentScreen);
    fill(active ? color(38, 94, 128) : color(26, 37, 52));
    stroke(active ? colInlet : color(72, 94, 118));
    strokeWeight(active ? 1.5f : 1.0f);
    rect(tabX[i], tabY[i], tabW[i], tabH[i], 5.0f * ui);
    fill(active ? colText : colMuted);
    textAlign(CENTER, CENTER);
    textSize(max(7, (isPortrait ? 7.4f : 8.2f) * ui));
    text(SCREEN_SHORT[i], tabX[i] + tabW[i] * 0.5f, tabY[i] + tabH[i] * 0.5f);
  }
}

void drawControls() {
  for (int i = 0; i < 10; i++) {
    boolean highlight = (i == 0 && running) || (i == 4) || (i == 9);
    int bg = highlight ? color(36, 80, 108) : color(29, 42, 58);
    if (i == 7) bg = color(50, 74, 42);
    if (i == 8) bg = color(74, 40, 44);

    fill(bg);
    stroke(highlight ? colInlet : color(84, 108, 134));
    strokeWeight(1.0f);
    rect(buttonX[i], buttonY[i], buttonW, buttonH, 5.0f * ui);

    String label = BUTTON_LABELS[i];
    if (i == 0) label = running ? "PAUSE" : "RUN";

    fill(colText);
    textAlign(CENTER, CENTER);
    textSize(max(8, 8.8f * ui));
    text(label, buttonX[i] + buttonW * 0.5f, buttonY[i] + buttonH * 0.5f);
  }
}

void drawStatusLine() {
  fill(colMuted);
  textAlign(LEFT, CENTER);
  textSize(max(7, 7.5f * ui));
  String statusMsg;
  if (currentScreen == 0) {
    statusMsg = "Drag 3D to orbit | Drag dial to scrub | Tap event (tap again to jump)";
  } else if (currentScreen == 1) {
    statusMsg = "Tap row to select/jump | Toggle SI/CI above | Check durations & tolerances";
  } else if (currentScreen == 2) {
    statusMsg = "Tap stage card to jump | Drag vertical depth gauge to position piston";
  } else {
    statusMsg = "Drag across x(θ)/Vp(θ) plot to scrub crank | Drag 3D preview to orbit";
  }
  text(statusMsg, 8.0f * ui, height - statusH * 0.55f);

  fill(colText);
  textAlign(RIGHT, CENTER);
  text((dieselMode ? "CI" : "SI") + " | SCREEN " + (currentScreen + 1) + "/" + TOTAL_SCREENS, width - 8.0f * ui, height - statusH * 0.55f);
}

void drawZoomButtons() {
  String[] zLbl = { "-", "+", "FIT" };
  for (int i = 0; i < 3; i++) {
    fill(20, 30, 44, 210);
    stroke(colBorder);
    strokeWeight(1.0f);
    rect(zoomBtnX[i], zoomBtnY[i], zoomBtnS, zoomBtnS, 4.0f * ui);
    fill(colText);
    textAlign(CENTER, CENTER);
    textSize(max(7, (i == 2 ? 6.8f : 10.5f) * ui));
    text(zLbl[i], zoomBtnX[i] + zoomBtnS * 0.5f, zoomBtnY[i] + zoomBtnS * 0.5f);
  }
}

// ============================================================
// SCREEN 1: 3D CUTAWAY, TIMING WHEEL & EVENT TABLE
// ============================================================

void drawScreen1Lab() {
  noFill();
  stroke(colBorder);
  strokeWeight(1.2f);
  rect(sceneX, sceneY, sceneW, sceneH, 7.0f * ui);

  fill(colText);
  textAlign(LEFT, TOP);
  textSize(max(8, 9.0f * ui));
  text("3D CUTAWAY | " + nf(simulatedRPM, 1, 0) + " RPM", sceneX + 8.0f * ui, sceneY + 6.0f * ui);

  fill(stateColor());
  textAlign(RIGHT, TOP);
  text(processName(), sceneX + sceneW - 8.0f * ui, sceneY + 6.0f * ui);

  fill(colText);
  textAlign(LEFT, BOTTOM);
  text("CRANK " + nf(crankDeg, 1, 1) + "° (" + tdcBdcLabel(crankDeg) + ")", sceneX + 8.0f * ui, sceneY + sceneH - 6.0f * ui);

  fill(colMuted);
  textAlign(RIGHT, BOTTOM);
  textSize(max(7, 7.8f * ui));
  text("Travel " + nf(pistonTravelMM(crankDeg), 1, 2) + " mm", sceneX + sceneW - 8.0f * ui, sceneY + sceneH - 6.0f * ui);

  drawZoomButtons();

  // Right / bottom card
  fill(colPanel);
  stroke(colBorder);
  strokeWeight(1.0f);
  rect(infoPanelX, infoPanelY, infoPanelW, infoPanelH, 7.0f * ui);

  drawTimingWheel();
  drawEventTable();
}

void drawTimingWheel() {
  float r = chartR;
  float cx = chartCX;
  float cy = chartCY;

  fill(colText);
  textAlign(CENTER, BOTTOM);
  textSize(max(8, 9.0f * ui));
  text(dieselMode ? "360° CI TIMING WHEEL" : "360° SI TIMING WHEEL", cx, cy - r - 18.0f * ui);

  // Subtle CW direction arrow outside top-right quadrant
  noFill();
  stroke(colMuted);
  strokeWeight(1.1f);
  arc(cx, cy, (r + 14.0f * ui) * 2, (r + 14.0f * ui) * 2, -HALF_PI + 0.35f, -HALF_PI + 1.05f);
  float cwAng = -HALF_PI + 1.05f;
  float awX = cx + cos(cwAng) * (r + 14.0f * ui);
  float awY = cy + sin(cwAng) * (r + 14.0f * ui);
  line(awX, awY, awX - 4.0f * ui, awY - 4.0f * ui);
  line(awX, awY, awX + 2.0f * ui, awY - 5.0f * ui);

  // Outer dial rim
  noFill();
  stroke(136, 155, 174);
  strokeWeight(1.2f);
  ellipse(cx, cy, r * 2, r * 2);

  for (int a = 0; a < 360; a += 10) {
    float rad = radians(a) - HALF_PI;
    float inner = (a % 30 == 0) ? r - 7.5f * ui : r - 3.2f * ui;
    stroke(a % 30 == 0 ? color(168, 186, 204) : color(88, 108, 128));
    strokeWeight(a % 30 == 0 ? 1.2f : 0.8f);
    line(cx + cos(rad) * inner, cy + sin(rad) * inner, cx + cos(rad) * r, cy + sin(rad) * r);
  }

  // Concentric port-open duration arcs
  float arcW = max(3.5f, 4.4f * ui);
  if (!dieselMode) {
    drawTimingArc(cx, cy, r - 9.0f * ui, inletOpenDeg, inletCloseDeg, colInlet, arcW);
  } else {
    drawTimingArc(cx, cy, r - 9.0f * ui, fuelOpenDeg, fuelCloseDeg, colIgnition, arcW);
  }
  drawTimingArc(cx, cy, r - 17.5f * ui, exhaustOpenDeg, 360.0f - exhaustOpenDeg, colExhaust, arcW);
  drawTimingArc(cx, cy, r - 25.5f * ui, transferOpenDeg, 360.0f - transferOpenDeg, colTransfer, arcW);

  // Textbook dashed radial lines for each timing event
  int count = eventCount();
  for (int i = 0; i < count; i++) {
    float ea = radians(getEventAngle(i)) - HALF_PI;
    int ec = eventColor(i);
    drawDashedLine2D(cx, cy, cx + cos(ea) * r, cy + sin(ea) * r, 4.0f * ui, 4.0f * ui, color(red(ec), green(ec), blue(ec), 135));
  }

  // TDC / BDC axes
  stroke(185, 200, 215, 130);
  strokeWeight(1.0f);
  line(cx, cy - r - 2.0f * ui, cx, cy + r + 2.0f * ui);
  line(cx - r - 2.0f * ui, cy, cx + r + 2.0f * ui, cy);

  fill(colText);
  textSize(max(7, 7.8f * ui));
  textAlign(CENTER, BOTTOM);
  text("TDC", cx, cy - r - 2.5f * ui);
  textAlign(CENTER, TOP);
  text("BDC", cx, cy + r + 3.0f * ui);

  // Smart radial staggering for outer event tags so close angles never collide
  float[] angles = new float[count];
  float[] tagRad = new float[count];
  for (int i = 0; i < count; i++) {
    angles[i] = getEventAngle(i);
    tagRad[i] = r + 10.5f * ui;
  }
  for (int i = 0; i < count; i++) {
    for (int j = 0; j < i; j++) {
      if (angularDistance(angles[i], angles[j]) < 16.0f) {
        tagRad[i] = (tagRad[j] < r + 14.0f * ui) ? r + 20.0f * ui : r + 10.5f * ui;
      }
    }
  }
  for (int i = 0; i < count; i++) {
    drawEventMarker(cx, cy, r, angles[i], eventColor(i), getEventTag(i), i == selectedEvent, tagRad[i]);
  }

  // Live crank needle
  float a = radians(crankDeg) - HALF_PI;
  stroke(255);
  strokeWeight(max(1.8f, 2.0f * ui));
  line(cx, cy, cx + cos(a) * (r - 1.5f * ui), cy + sin(a) * (r - 1.5f * ui));
  noStroke();
  fill(255);
  ellipse(cx + cos(a) * (r - 1.5f * ui), cy + sin(a) * (r - 1.5f * ui), 5.5f * ui, 5.5f * ui);
  ellipse(cx, cy, 4.8f * ui, 4.8f * ui);

  // Legend below dial
  float legY = cy + r + 18.0f * ui;
  textAlign(CENTER, TOP);
  textSize(max(6, 7.0f * ui));
  fill(dieselMode ? colIgnition : colInlet);
  text(dieselMode ? "FUEL" : "INLET", cx - r * 0.65f, legY);
  fill(colExhaust);
  text("EXH", cx, legY);
  fill(colTransfer);
  text(dieselMode ? "SCAV" : "TRANS", cx + r * 0.65f, legY);
}

void drawTimingArc(float cx, float cy, float radius, float startDeg, float endDeg, int c, float sw) {
  if (radius < 4) return;
  float s = radians(wrap360(startDeg)) - HALF_PI;
  float e = radians(wrap360(endDeg)) - HALF_PI;
  if (e <= s) e += TWO_PI;
  noFill();
  stroke(c);
  strokeWeight(sw);
  arc(cx, cy, radius * 2, radius * 2, s, e);
}

void drawDashedLine2D(float x1, float y1, float x2, float y2, float dashLen, float gapLen, int c) {
  float d = dist(x1, y1, x2, y2);
  if (d < 1.0f) return;
  float step = dashLen + gapLen;
  stroke(c);
  strokeWeight(0.9f);
  for (float t = 0; t < d; t += step) {
    float t1 = t / d;
    float t2 = min(1.0f, (t + dashLen) / d);
    line(lerp(x1, x2, t1), lerp(y1, y2, t1), lerp(x1, x2, t2), lerp(y1, y2, t2));
  }
}

void drawEventMarker(float cx, float cy, float radius, float degs, int c, String tag, boolean active, float labelR) {
  float a = radians(degs) - HALF_PI;
  float x = cx + cos(a) * radius;
  float y = cy + sin(a) * radius;
  stroke(c);
  strokeWeight(active ? 2.4f * ui : 1.4f * ui);
  line(cx + cos(a) * (radius - 8.0f * ui), cy + sin(a) * (radius - 8.0f * ui), x, y);
  noStroke();
  fill(c);
  float dot = active ? 7.0f * ui : 4.6f * ui;
  ellipse(x, y, dot, dot);

  fill(c);
  textAlign(CENTER, CENTER);
  textSize(max(6, 7.0f * ui));
  text(tag, cx + cos(a) * labelR, cy + sin(a) * labelR);
}

void drawEventTable() {
  float x = eventPanelX;
  float y = eventPanelY;
  float w = eventPanelW;
  int count = eventCount();

  fill(colText);
  textAlign(LEFT, TOP);
  textSize(max(8, 9.2f * ui));
  text("TIMING EVENTS", x, y);

  fill(colMuted);
  textSize(max(6, 7.0f * ui));
  text("TARGET / MEASURED (TAP)", x, y + 12.0f * ui);

  float valColX = x + max(30.0f * ui, w * 0.22f);
  for (int i = 0; i < count; i++) {
    float yy = eventRowsTop + i * eventRowH;
    if (i == selectedEvent) {
      noStroke();
      fill(48, 72, 98, 228);
      rect(x - 4.0f * ui, yy, w + 2.0f * ui, eventRowH - 2.0f * ui, 4.0f * ui);
    }

    float cy = yy + (eventRowH - 2.0f * ui) * 0.5f;
    fill(eventColor(i));
    textAlign(LEFT, CENTER);
    textSize(max(7, 8.0f * ui));
    text(getEventName(i), x, cy);

    fill(colText);
    textSize(max(6.5f, 7.5f * ui));
    text(formatEventValue(i), valColX, cy);

    float m = getMeasured(i);
    fill(Float.isNaN(m) ? colMuted : colMeasured);
    textAlign(RIGHT, CENTER);
    textSize(max(6.5f, 7.5f * ui));
    text(Float.isNaN(m) ? "--" : nf(m, 1, 1) + "°", x + w - 4.0f * ui, cy);
  }

  float infoY = eventRowsTop + 7 * eventRowH + 4.0f * ui;
  fill(colText);
  textAlign(LEFT, TOP);
  textSize(max(7, 7.6f * ui));
  text("Sel: " + getEventLong(selectedEvent), x, infoY);

  float selM = getMeasured(selectedEvent);
  if (!Float.isNaN(selM)) {
    float err = signedAngleError(selM, getEventAngle(selectedEvent));
    fill(abs(err) <= measurementTolerance ? colGood : colWarn);
    text("ERR: " + (err > 0 ? "+" : "") + nf(err, 1, 1) + "° (±" + nf(measurementTolerance, 1, 1) + "°)", x, infoY + 11.5f * ui);
  } else {
    fill(colMuted);
    text("ERR: press MARK to record", x, infoY + 11.5f * ui);
  }

  fill(transferOpenDeg < exhaustOpenDeg ? colWarn : colMuted);
  textSize(max(6, 7.0f * ui));
  if (transferOpenDeg < exhaustOpenDeg) {
    text("WARN: TPO < EPO (blowback!)", x, infoY + 23.0f * ui);
  } else {
    text("ROOF EXH:" + nf(exhaustRoofMM, 1, 1) + " TR:" + nf(transferRoofMM, 1, 1) + "mm", x, infoY + 23.0f * ui);
  }
}

// ============================================================
// SCREEN 2: MEASUREMENT REPORT, DURATIONS & EFFECTIVE STROKE
// ============================================================

void drawScreen2Report() {
  float pad = 6.0f * ui;
  float rightX = isPortrait ? pad : (s2LeftX + s2LeftW + pad);
  float rightY = isPortrait ? (s2LeftY + s2LeftH + pad) : mainY;
  float rightW = isPortrait ? (width - pad * 2.0f) : (width - rightX - pad);
  float rightH = isPortrait ? (mainH - s2LeftH - pad) : mainH;

  // ---- Left panel: Event Comparison Table ----
  fill(colPanel);
  stroke(colBorder);
  strokeWeight(1.0f);
  rect(s2LeftX, s2LeftY, s2LeftW, s2LeftH, 7.0f * ui);

  fill(colText);
  textAlign(LEFT, TOP);
  textSize(max(8.5f, 10.0f * ui));
  text((dieselMode ? "CI DIESEL" : "SI PETROL") + " MEASUREMENT REPORT", s2LeftX + 10.0f * ui, s2LeftY + 8.0f * ui);

  float thY = s2LeftY + 25.0f * ui;
  fill(colMuted);
  textSize(max(6.5f, 7.4f * ui));
  textAlign(LEFT, TOP);
  text("EVT", s2LeftX + 10.0f * ui, thY);
  text("TARGET", s2LeftX + s2LeftW * 0.14f, thY);
  text("REF", s2LeftX + s2LeftW * 0.34f, thY);
  text("MEAS", s2LeftX + s2LeftW * 0.50f, thY);
  text("ERROR", s2LeftX + s2LeftW * 0.67f, thY);
  textAlign(RIGHT, TOP);
  text("STATUS", s2LeftX + s2LeftW - 10.0f * ui, thY);

  stroke(58, 76, 94);
  line(s2LeftX + 8.0f * ui, thY + 13.0f * ui, s2LeftX + s2LeftW - 8.0f * ui, thY + 13.0f * ui);

  int count = eventCount();
  for (int i = 0; i < count; i++) {
    float yy = s2TableTop + i * s2RowH;
    if (i == selectedEvent) {
      noStroke();
      fill(48, 70, 96, 224);
      rect(s2LeftX + 6.0f * ui, yy, s2LeftW - 12.0f * ui, s2RowH - 2.0f * ui, 4.0f * ui);
    } else if (i % 2 == 1) {
      noStroke();
      fill(26, 37, 52, 190);
      rect(s2LeftX + 6.0f * ui, yy, s2LeftW - 12.0f * ui, s2RowH - 2.0f * ui, 3.0f * ui);
    }

    float cy = yy + (s2RowH - 2.0f * ui) * 0.5f;
    float target = getEventAngle(i);
    float m = getMeasured(i);

    textSize(max(7, 8.0f * ui));
    textAlign(LEFT, CENTER);
    fill(eventColor(i));
    text(getEventName(i), s2LeftX + 10.0f * ui, cy);

    fill(colText);
    text(nf(target, 1, 1) + "°", s2LeftX + s2LeftW * 0.14f, cy);

    fill(colMuted);
    text(nf(getRefAngle(i), 1, 1) + "°", s2LeftX + s2LeftW * 0.34f, cy);

    if (!Float.isNaN(m)) {
      float err = signedAngleError(m, target);
      boolean ok = abs(err) <= measurementTolerance;
      fill(colMeasured);
      text(nf(m, 1, 1) + "°", s2LeftX + s2LeftW * 0.50f, cy);
      fill(ok ? colGood : colWarn);
      text((err > 0 ? "+" : "") + nf(err, 1, 2) + "°", s2LeftX + s2LeftW * 0.67f, cy);
      textAlign(RIGHT, CENTER);
      text(ok ? "PASS" : "CHECK", s2LeftX + s2LeftW - 10.0f * ui, cy);
    } else {
      fill(colMuted);
      text("--", s2LeftX + s2LeftW * 0.50f, cy);
      text("--", s2LeftX + s2LeftW * 0.67f, cy);
      textAlign(RIGHT, CENTER);
      text("PEND", s2LeftX + s2LeftW - 10.0f * ui, cy);
    }
  }

  fill(colMuted);
  textAlign(LEFT, BOTTOM);
  textSize(max(6, 6.8f * ui));
  text("Tip: Tap a row to select it, tap again to pause & jump crank to that event.", s2LeftX + 10.0f * ui, s2LeftY + s2LeftH - 6.0f * ui);

  // ---- Right panel: Port Durations + Validation + Buttons ----
  fill(colPanel);
  stroke(colBorder);
  strokeWeight(1.0f);
  rect(rightX, rightY, rightW, rightH, 7.0f * ui);

  float px = rightX + 10.0f * ui;
  float pw = rightW - 20.0f * ui;
  float py = rightY + 8.0f * ui;

  fill(colText);
  textAlign(LEFT, TOP);
  textSize(max(8.5f, 9.8f * ui));
  text("DURATIONS & CHECKS", px, py);

  float exhDur = getExhaustDuration();
  float trDur = getTransferDuration();
  float thirdDur = dieselMode ? getFuelDuration() : getInletDuration();
  float blowdown = transferOpenDeg - exhaustOpenDeg;
  float effStrokeMM = exhaustRoofMM;

  float barTop = py + 19.0f * ui;
  float barStep = constrain((rightH * 0.36f) / 3.0f, 19.0f * ui, 34.0f * ui);
  drawDurationBar(px, barTop, pw, "EXHAUST OPEN", exhDur, 180.0f, colExhaust);
  drawDurationBar(px, barTop + barStep, pw, dieselMode ? "SCAVENGE OPEN" : "TRANSFER OPEN", trDur, 180.0f, colTransfer);
  drawDurationBar(px, barTop + barStep * 2.0f, pw, dieselMode ? "FUEL INJECTION" : "INLET OPEN", thirdDur, 180.0f, dieselMode ? colIgnition : colInlet);

  float sumY = barTop + barStep * 3.0f + 4.0f * ui;
  float cardH = max(56.0f * ui, rightY + rightH - sumY - s2BtnH[0] - 20.0f * ui);
  fill(colPanelAlt);
  noStroke();
  rect(px, sumY, pw, cardH, 6.0f * ui);

  int done = measuredCount();
  float avgErr = averageMeasurementError();
  boolean allDone = allEventsMeasured();
  float textY = sumY + 7.0f * ui;
  float tStep = constrain((cardH - 14.0f * ui) / 4.2f, 12.0f * ui, 20.0f * ui);

  textSize(max(7, 8.2f * ui));
  textAlign(LEFT, TOP);
  fill(blowdown < 0 ? colWarn : colText);
  text("Blowdown lead (TPO-EPO): " + nf(blowdown, 1, 1) + "°" + (blowdown < 0 ? " [BAD]" : ""), px + 8.0f * ui, textY);
  fill(colMuted);
  text("Eff. stroke (EPC->TDC): " + nf(effStrokeMM, 1, 2) + " mm (" + nf(effStrokeMM / STROKE_MM * 100.0f, 1, 1) + "%)", px + 8.0f * ui, textY + tStep);
  text("Recorded: " + done + "/" + count + "  |  Avg abs err: " + (done == 0 ? "--" : nf(avgErr, 1, 2) + "°"), px + 8.0f * ui, textY + tStep * 2.0f);

  int vCol = allDone ? (measurementValid ? colGood : colWarn) : colMeasured;
  String vText = allDone
    ? (measurementValid ? "PASS (ALL <= ±" + nf(measurementTolerance, 1, 1) + "°)" : "OUT OF TOLERANCE")
    : "INCOMPLETE (" + (count - done) + " LEFT)";
  fill(vCol);
  text("STATUS: " + vText, px + 8.0f * ui, textY + tStep * 3.1f);

  String[] s2Labels = {
    "TOL ±" + nf(measurementTolerance, 1, 1) + "°",
    "DEMO FILL",
    "CLEAR"
  };
  for (int i = 0; i < 3; i++) {
    fill(i == 0 ? color(38, 74, 98) : (i == 1 ? color(40, 86, 62) : color(82, 44, 48)));
    stroke(colBorder);
    strokeWeight(1.0f);
    rect(s2BtnX[i], s2BtnY[i], s2BtnW[i], s2BtnH[i], 5.0f * ui);
    fill(colText);
    textAlign(CENTER, CENTER);
    textSize(max(7, 7.8f * ui));
    text(s2Labels[i], s2BtnX[i] + s2BtnW[i] * 0.5f, s2BtnY[i] + s2BtnH[i] * 0.5f);
  }
}

void drawDurationBar(float x, float y, float w, String label, float degVal, float maxDeg, int c) {
  fill(c);
  textAlign(LEFT, TOP);
  textSize(max(6.8f, 7.8f * ui));
  text(label, x, y);
  fill(colText);
  textAlign(RIGHT, TOP);
  text(nf(degVal, 1, 1) + "°", x + w, y);

  float trackY = y + 11.5f * ui;
  float trackH = max(5.5f, 7.5f * ui);
  noStroke();
  fill(34, 47, 62);
  rect(x, trackY, w, trackH, 3.0f * ui);
  fill(c);
  rect(x, trackY, w * constrain(degVal / maxDeg, 0.0f, 1.0f), trackH, 3.0f * ui);
}

// ============================================================
// SCREEN 3: 4-STAGE SEQUENCE, LIVE CUTAWAY & DEPTH GAUGE
// ============================================================

void drawScreen3Sequence() {
  int activeStage = currentStageIndex(crankDeg);
  String[] titles = dieselMode ? STAGE_TITLES_CI : STAGE_TITLES_SI;
  String[] subs = dieselMode ? STAGE_SUBS_CI : STAGE_SUBS_SI;

  for (int i = 0; i < 4; i++) {
    boolean act = (i == activeStage);
    int sc = stageColorByIndex(i);
    fill(act ? colPanelAlt : colPanel);
    stroke(act ? sc : colBorder);
    strokeWeight(act ? 2.0f : 1.0f);
    rect(s3StageX[i], s3StageY[i], s3StageW[i], s3StageH[i], 6.0f * ui);

    fill(act ? sc : colText);
    textAlign(LEFT, TOP);
    textSize(max(7, 8.0f * ui));
    text(titles[i], s3StageX[i] + 7.0f * ui, s3StageY[i] + 5.0f * ui);

    fill(colMuted);
    textSize(max(5.8f, 6.5f * ui));
    text(subs[i], s3StageX[i] + 7.0f * ui, s3StageY[i] + 16.5f * ui);

    float schW = min(s3StageW[i] * 0.40f, s3StageH[i] * 0.58f);
    float schH = s3StageH[i] - 32.0f * ui;
    if (schH > 18.0f * ui) {
      drawMiniCycleSchematic(s3StageX[i] + (s3StageW[i] - schW) * 0.5f, s3StageY[i] + 27.0f * ui, schW, schH, i, act);
    }
  }

  drawCombustionScavengingView(s3CombX, s3CombY, s3CombW, s3CombH);
  drawPistonPositionPanel(s3MeasX, s3MeasY, s3MeasW, s3MeasH);
}

void drawMiniCycleSchematic(float x, float y, float w, float h, int stage, boolean active) {
  float cx = x + w * 0.5f;
  float cylW = w * 0.66f;
  float cylX = cx - cylW * 0.5f;
  float cylY = y + h * 0.12f;
  float cylH = h * 0.78f;

  float pFrac = (stage == 0) ? 0.30f : (stage == 1 ? 0.24f : (stage == 2 ? 0.60f : 0.76f));
  float pTop = cylY + cylH * pFrac;
  float pH = cylH * 0.22f;

  stroke(active ? color(180, 202, 222) : color(92, 110, 128));
  strokeWeight(1.0f);
  fill(15, 23, 33);
  rect(cylX, cylY, cylW, cylH, 2.0f * ui);

  noStroke();
  if (stage == 0) fill(55, 185, 255, active ? 115 : 48);
  else if (stage == 1) fill(255, 178, 52, active ? 160 : 62);
  else if (stage == 2) fill(255, 96, 66, active ? 135 : 52);
  else fill(68, 220, 155, active ? 125 : 48);
  rect(cylX + 1, cylY + 1, cylW - 2, max(2, pTop - cylY - 1));

  fill(active ? color(198, 208, 220) : color(135, 148, 162));
  rect(cylX + 2, pTop, cylW - 4, min(pH, cylY + cylH - pTop - 1), 1.5f);

  if (stage == 0) {
    drawArrow2D(cx, pTop - 2, cx, cylY + 4, colInlet, 1.4f, 3.2f * ui);
  } else if (stage == 1) {
    fill(255, 238, 112);
    ellipse(cx, cylY + 4, 5.2f * ui, 5.2f * ui);
    drawArrow2D(cx, cylY + 9, cx, pTop - 2, colIgnition, 1.4f, 3.2f * ui);
  } else if (stage == 2) {
    drawArrow2D(cylX + cylW * 0.65f, cylY + cylH * 0.45f, cylX + cylW + 6.5f * ui, cylY + cylH * 0.45f, colExhaust, 1.4f, 3.2f * ui);
  } else {
    drawArrow2D(cylX - 6.0f * ui, cylY + cylH * 0.55f, cx - 2, cylY + cylH * 0.24f, colTransfer, 1.4f, 3.2f * ui);
    drawArrow2D(cx + 2, cylY + cylH * 0.26f, cylX + cylW + 6.5f * ui, cylY + cylH * 0.50f, colExhaust, 1.4f, 3.2f * ui);
  }
}

void drawCombustionScavengingView(float x, float y, float w, float h) {
  fill(colPanel);
  stroke(colBorder);
  strokeWeight(1.0f);
  rect(x, y, w, h, 7.0f * ui);

  fill(colText);
  textAlign(LEFT, TOP);
  textSize(max(8, 9.0f * ui));
  text("2D LIVE CUTAWAY & SCAVENGING", x + 10.0f * ui, y + 7.0f * ui);

  fill(stateColor());
  textAlign(RIGHT, TOP);
  text(processName(), x + w - 10.0f * ui, y + 7.0f * ui);

  // Scaled geometry matching 3D piston-skirt kinematics
  float strokePx = h * 0.34f;
  float pxMM = strokePx / STROKE_MM;
  float cylW = min(w * 0.34f, strokePx * 0.96f);
  float cylX = x + (w - cylW) * 0.5f;
  float cylTopY = y + 28.0f * ui;
  float tdcCrownY = cylTopY + CLEARANCE_MM * pxMM;
  float bdcCrownY = tdcCrownY + strokePx;
  float pH = PISTON_HEIGHT_MM * pxMM;
  float cylBottomY = bdcCrownY + pH * 0.88f;

  float travelMM = pistonTravelMM(crankDeg);
  float crownY = tdcCrownY + travelMM * pxMM;
  float exhRoofY = tdcCrownY + exhaustRoofMM * pxMM;
  float trRoofY = tdcCrownY + transferRoofMM * pxMM;
  float inRoofY = tdcCrownY + inletRoofMM * pxMM;
  float exhH = max(4.0f * ui, bdcCrownY - exhRoofY);
  float trH = max(4.0f * ui, bdcCrownY - trRoofY);
  float inH = 12.0f * pxMM;

  float crankR = CRANK_RADIUS * pxMM * 0.65f;
  float ccR = cylW * 0.62f;
  float ccCX = cylX + cylW * 0.5f;
  float ccCY = cylBottomY + ccR * 0.42f;

  boolean exhOpen = isExhaustOpen(crankDeg);
  boolean trOpen = isTransferOpen(crankDeg);
  boolean inOpen = !dieselMode && isInletOpen(crankDeg);

  // Circular crankcase cutaway at bottom
  fill(16, 24, 34);
  stroke(135, 158, 180);
  strokeWeight(1.5f);
  ellipse(ccCX, ccCY, ccR * 2, ccR * 2);

  // Cylinder cavity
  noStroke();
  fill(14, 21, 30);
  rect(cylX, cylTopY, cylW, cylBottomY - cylTopY + 4.0f * ui);

  // Chamber tint by phase
  float chamberH = max(3.0f, crownY - cylTopY);
  if (trOpen) {
    fill(68, 220, 155, 88);
    rect(cylX + 2, cylTopY + 2, cylW * 0.52f, chamberH - 2);
    fill(255, 110, 70, 92);
    rect(cylX + cylW * 0.52f, cylTopY + 2, cylW * 0.48f - 2, chamberH - 2);
  } else if (exhOpen) {
    fill(255, 112, 70, 118);
    rect(cylX + 2, cylTopY + 2, cylW - 4, chamberH - 2);
  } else if (isPowerOrIgnition(crankDeg)) {
    fill(255, 186, 56, 155);
    rect(cylX + 2, cylTopY + 2, cylW - 4, chamberH - 2);
  } else {
    float comp = 1.0f - travelMM / STROKE_MM;
    fill(55, 188, 255, (int) lerp(42, 155, comp));
    rect(cylX + 2, cylTopY + 2, cylW - 4, chamberH - 2);
  }

  // Left Transfer Duct from crankcase up to transfer port
  float ductW = cylW * 0.24f;
  fill(trOpen ? color(58, 212, 148, 195) : color(36, 48, 62));
  stroke(trOpen ? colTransfer : colBorder);
  strokeWeight(1.1f);
  rect(cylX - ductW, trRoofY, ductW, ccCY - trRoofY, 3.0f * ui);

  // Right Exhaust Duct
  fill(exhOpen ? color(255, 105, 70, 200) : color(36, 48, 62));
  stroke(exhOpen ? colExhaust : colBorder);
  rect(cylX + cylW, exhRoofY, ductW * 1.25f, exhH, 2.0f * ui);

  // Right Lower Inlet Duct (SI mode only)
  if (!dieselMode) {
    fill(inOpen ? color(54, 190, 255, 200) : color(36, 48, 62));
    stroke(inOpen ? colInlet : colBorder);
    rect(cylX + cylW, inRoofY, ductW * 1.25f, inH, 2.0f * ui);
  }

  // Cylinder walls
  noFill();
  stroke(162, 184, 204);
  strokeWeight(1.7f);
  line(cylX, cylTopY, cylX, cylBottomY);
  line(cylX + cylW, cylTopY, cylX + cylW, cylBottomY);
  line(cylX, cylTopY, cylX + cylW, cylTopY);

  // Spark plug / Fuel injector top center
  float spX = ccCX;
  fill(dieselMode ? colIgnition : color(226, 230, 224));
  noStroke();
  rect(spX - 3.5f * ui, cylTopY - 12.0f * ui, 7.0f * ui, 14.0f * ui, 2.0f * ui);

  if (!dieselMode) {
    float sinceIgn = wrap360(crankDeg - ignitionDeg);
    if (sinceIgn >= 0 && sinceIgn < 48.0f) {
      float waveR = map(sinceIgn, 0, 48.0f, 5.0f * ui, min(cylW * 0.50f, chamberH * 0.90f));
      noFill();
      stroke(255, 240, 128, map(sinceIgn, 0, 48.0f, 240, 25));
      strokeWeight(2.8f * ui);
      ellipse(spX, cylTopY + 6.0f * ui, waveR * 2, waveR * 1.4f);
    }
  } else if (isFuelOpen(crankDeg)) {
    fill(255, 215, 75, 205);
    noStroke();
    triangle(spX, cylTopY + 4.0f * ui, spX - 18.0f * ui, cylTopY + 26.0f * ui, spX + 18.0f * ui, cylTopY + 26.0f * ui);
  }

  // Connecting rod + crank inside cutaway
  float th = radians(crankDeg);
  float cpX = ccCX + crankR * sin(th);
  float cpY = ccCY - crankR * cos(th);
  float pinY = crownY + PIN_BELOW_CROWN_MM * pxMM;
  stroke(196, 206, 218);
  strokeWeight(4.0f * ui);
  line(ccCX, pinY, cpX, cpY);
  stroke(120, 136, 152);
  strokeWeight(5.0f * ui);
  line(ccCX, ccCY, cpX, cpY);
  noStroke();
  fill(220, 180, 82);
  ellipse(cpX, cpY, 7.0f * ui, 7.0f * ui);
  fill(145, 160, 175);
  ellipse(ccCX, ccCY, 8.0f * ui, 8.0f * ui);

  // Piston body + deflector crown
  fill(180, 192, 205);
  stroke(80, 96, 112);
  strokeWeight(1.1f);
  rect(cylX + 2.5f, crownY, cylW - 5.0f, pH, 2.5f * ui);
  if (!dieselMode) {
    beginShape();
    vertex(cylX + cylW * 0.14f, crownY);
    vertex(cylX + cylW * 0.30f, crownY - 6.5f * ui);
    vertex(cylX + cylW * 0.56f, crownY);
    endShape(CLOSE);
  }

  // Animated flow arrows
  float pulse = sin(frameCount * 0.18f) * 2.5f * ui;
  if (trOpen) {
    drawArrow2D(cylX - ductW * 0.5f, ccCY - 4.0f * ui, cylX - ductW * 0.5f, trRoofY + 6.0f * ui, colTransfer, 2.0f * ui, 4.5f * ui);
    drawArrow2D(cylX + 5.0f * ui, trRoofY + 4.0f * ui, cylX + cylW * 0.36f, cylTopY + 12.0f * ui + pulse, colTransfer, 2.0f * ui, 4.5f * ui);
    drawArrow2D(cylX + cylW * 0.56f, cylTopY + 16.0f * ui, cylX + cylW * 0.94f, exhRoofY + exhH * 0.5f, colExhaust, 1.8f * ui, 4.5f * ui);
  }
  if (exhOpen) {
    drawArrow2D(cylX + cylW + 2, exhRoofY + exhH * 0.5f, cylX + cylW + ductW * 1.55f + pulse, exhRoofY + exhH * 0.5f, colExhaust, 2.0f * ui, 4.5f * ui);
  }
  if (inOpen) {
    drawArrow2D(cylX + cylW + ductW * 1.65f, inRoofY + inH * 0.5f, cylX + cylW + 3.0f * ui, inRoofY + inH * 0.5f, colInlet, 2.0f * ui, 4.5f * ui);
  }

  textSize(max(6, 7.0f * ui));
  fill(colTransfer);
  textAlign(RIGHT, CENTER);
  text(dieselMode ? "SCAV" : "TRANS", cylX - ductW - 4.0f * ui, trRoofY + trH * 0.5f);
  fill(colExhaust);
  textAlign(LEFT, CENTER);
  text("EXH", cylX + cylW + ductW * 1.32f + 4.0f * ui, exhRoofY + exhH * 0.5f);
  if (!dieselMode) {
    fill(colInlet);
    text("INLET", cylX + cylW + ductW * 1.32f + 4.0f * ui, inRoofY + inH * 0.5f);
  }
}

void drawPistonPositionPanel(float x, float y, float w, float h) {
  fill(colPanel);
  stroke(colBorder);
  strokeWeight(1.0f);
  rect(x, y, w, h, 7.0f * ui);

  fill(colText);
  textAlign(LEFT, TOP);
  textSize(max(8, 9.0f * ui));
  text("LIVE PISTON & DEPTH GAUGE (DRAG)", x + 10.0f * ui, y + 7.0f * ui);

  float travelMM = pistonTravelMM(crankDeg);
  float aboveBDC = STROKE_MM - travelMM;
  float velMS = pistonVelocityMS(crankDeg, simulatedRPM);
  float rodAng = rodAngleDeg(crankDeg);

  // Scrubbable vertical stroke gauge
  fill(14, 22, 32);
  stroke(colBorder);
  strokeWeight(1.0f);
  rect(s3GaugeX, s3GaugeY, s3GaugeW, s3GaugeH, 4.0f * ui);

  float exhY = s3GaugeY + (exhaustRoofMM / STROKE_MM) * s3GaugeH;
  float trY = s3GaugeY + (transferRoofMM / STROKE_MM) * s3GaugeH;
  stroke(colExhaust);
  strokeWeight(1.6f);
  line(s3GaugeX - 4.0f * ui, exhY, s3GaugeX + s3GaugeW + 4.0f * ui, exhY);
  stroke(colTransfer);
  line(s3GaugeX - 4.0f * ui, trY, s3GaugeX + s3GaugeW + 4.0f * ui, trY);

  float pY = s3GaugeY + (travelMM / STROKE_MM) * s3GaugeH;
  noStroke();
  fill(54, 190, 255, 95);
  rect(s3GaugeX + 2, s3GaugeY + 2, s3GaugeW - 4, max(0, pY - s3GaugeY - 2));
  fill(colMeasured);
  rect(s3GaugeX - 3.0f * ui, pY - 2.5f * ui, s3GaugeW + 6.0f * ui, 5.0f * ui, 2.0f * ui);

  fill(colMuted);
  textSize(max(6, 6.6f * ui));
  textAlign(CENTER, BOTTOM);
  text("0 TDC", s3GaugeX + s3GaugeW * 0.5f, s3GaugeY - 2.0f * ui);
  textAlign(CENTER, TOP);
  text("60 BDC", s3GaugeX + s3GaugeW * 0.5f, s3GaugeY + s3GaugeH + 2.0f * ui);

  // Telemetry rows
  float rx = s3GaugeX + s3GaugeW + 18.0f * ui;
  float rw = x + w - rx - 10.0f * ui;
  float ly = y + 32.0f * ui;
  float step = constrain((h - 74.0f * ui) / 6.0f, 15.0f * ui, 27.0f * ui);

  drawTelemetryRow(rx, ly + step * 0, rw, "Crank angle", nf(crankDeg, 1, 1) + "° (" + tdcBdcLabel(crankDeg) + ")", colText);
  drawTelemetryRow(rx, ly + step * 1, rw, "From TDC", nf(travelMM, 1, 2) + " mm (" + nf(travelMM / STROKE_MM * 100.0f, 1, 1) + "%)", colInlet);
  drawTelemetryRow(rx, ly + step * 2, rw, "Above BDC", nf(aboveBDC, 1, 2) + " mm", colText);
  drawTelemetryRow(rx, ly + step * 3, rw, "Piston vel (Vp)", (velMS >= 0 ? "+" : "") + nf(velMS, 1, 3) + " m/s", colIgnition);
  drawTelemetryRow(rx, ly + step * 4, rw, "Rod obliquity", nf(rodAng, 1, 2) + "°", colMuted);
  drawTelemetryRow(rx, ly + step * 5, rw, "Port roof E / T", nf(exhaustRoofMM, 1, 1) + " / " + nf(transferRoofMM, 1, 1) + " mm", colTransfer);

  // Status LED badges
  float ledY = y + h - 29.0f * ui;
  float ledGap = 4.0f * ui;
  float ledW = (rw - ledGap * 3.0f) / 4.0f;
  float ledH = 21.0f * ui;
  drawStatusBadge(rx + (ledW + ledGap) * 0, ledY, ledW, ledH, dieselMode ? "FUEL" : "INLET", dieselMode ? isFuelOpen(crankDeg) : isInletOpen(crankDeg), dieselMode ? colIgnition : colInlet);
  drawStatusBadge(rx + (ledW + ledGap) * 1, ledY, ledW, ledH, "EXH", isExhaustOpen(crankDeg), colExhaust);
  drawStatusBadge(rx + (ledW + ledGap) * 2, ledY, ledW, ledH, dieselMode ? "SCAV" : "TRANS", isTransferOpen(crankDeg), colTransfer);
  drawStatusBadge(rx + (ledW + ledGap) * 3, ledY, ledW, ledH, dieselMode ? "IGN" : "SPARK", dieselMode ? isFuelOpen(crankDeg) : (angularDistance(crankDeg, ignitionDeg) < 4.5f), colIgnition);
}

void drawTelemetryRow(float x, float y, float w, String k, String v, int vc) {
  textSize(max(6.8f, 7.6f * ui));
  fill(colMuted);
  textAlign(LEFT, TOP);
  text(k, x, y);
  fill(vc);
  textAlign(RIGHT, TOP);
  text(v, x + w, y);
}

void drawStatusBadge(float x, float y, float w, float h, String label, boolean on, int c) {
  fill(on ? color(red(c), green(c), blue(c), 195) : color(30, 40, 52));
  stroke(on ? c : colBorder);
  strokeWeight(1.0f);
  rect(x, y, w, h, 4.0f * ui);
  fill(on ? color(10, 16, 24) : colMuted);
  textAlign(CENTER, CENTER);
  textSize(max(6, 6.8f * ui));
  text(label + (on ? " ON" : ""), x + w * 0.5f, y + h * 0.5f);
}

// ============================================================
// SCREEN 4: INTERACTIVE SLIDER-CRANK CURVES & SYNC 3D PREVIEW
// ============================================================

void drawScreen4FullCalibration() {
  drawSliderCrankGraph(s4GraphX, s4GraphY, s4GraphW, s4GraphH);
  drawCalibrationCard(s4CalX, s4CalY, s4CalW, s4CalH);

  noFill();
  stroke(colBorder);
  strokeWeight(1.2f);
  rect(s4EngX, s4EngY, s4EngW, s4EngH, 7.0f * ui);

  fill(colText);
  textAlign(LEFT, TOP);
  textSize(max(8, 8.6f * ui));
  text("SYNC 3D VIEW", s4EngX + 8.0f * ui, s4EngY + 6.0f * ui);

  fill(stateColor());
  textAlign(RIGHT, TOP);
  text(nf(crankDeg, 1, 1) + "°", s4EngX + s4EngW - 8.0f * ui, s4EngY + 6.0f * ui);

  drawZoomButtons();
}

void drawSliderCrankGraph(float x, float y, float w, float h) {
  fill(colPanel);
  stroke(colBorder);
  strokeWeight(1.0f);
  rect(x, y, w, h, 7.0f * ui);

  fill(colText);
  textAlign(LEFT, TOP);
  textSize(max(7.8f, 9.0f * ui));
  text("SLIDER-CRANK x(θ) & Vp(θ)  [DRAG TO SCRUB]", x + 10.0f * ui, y + 7.0f * ui);

  // Compact colour legend top-right of plot
  textSize(max(6.2f, 7.0f * ui));
  textAlign(RIGHT, TOP);
  fill(colInlet);
  text("x(θ) mm", x + w - 58.0f * ui, y + 8.0f * ui);
  fill(colIgnition);
  text("Vp(θ) m/s", x + w - 10.0f * ui, y + 8.0f * ui);

  float gx = s4PlotX;
  float gy = s4PlotY;
  float gw = s4PlotW;
  float gh = s4PlotH;

  fill(13, 20, 29);
  stroke(58, 76, 94);
  strokeWeight(1.0f);
  rect(gx, gy, gw, gh);

  // Port open angle bands
  drawAngleBand(gx, gy, gw, gh, exhaustOpenDeg, 360.0f - exhaustOpenDeg, colExhaust, 36);
  drawAngleBand(gx, gy, gw, gh, transferOpenDeg, 360.0f - transferOpenDeg, colTransfer, 42);
  if (!dieselMode) {
    drawAngleBandWrap(gx, gy, gw, gh, inletOpenDeg, inletCloseDeg, colInlet, 30);
  } else {
    drawAngleBandWrap(gx, gy, gw, gh, fuelOpenDeg, fuelCloseDeg, colIgnition, 36);
  }

  // Left axis (0–60 mm) & horizontal grid
  for (int mm = 0; mm <= 60; mm += 15) {
    float yy = gy + (mm / STROKE_MM) * gh;
    stroke(44, 62, 78);
    strokeWeight(0.8f);
    line(gx, yy, gx + gw, yy);
    fill(colMuted);
    textAlign(RIGHT, CENTER);
    textSize(max(6, 6.8f * ui));
    text(mm + "", gx - 4.0f * ui, yy);
  }

  // Right axis (velocity scale m/s)
  float maxV = max(0.01f, (CRANK_RADIUS / 1000.0f) * (TWO_PI * simulatedRPM / 60.0f) * 1.08f);
  fill(colIgnition);
  textAlign(LEFT, CENTER);
  textSize(max(6, 6.6f * ui));
  text("+" + nf(maxV, 1, 2), gx + gw + 4.0f * ui, gy + 5.0f * ui);
  text("0.00", gx + gw + 4.0f * ui, gy + gh * 0.5f);
  text("-" + nf(maxV, 1, 2), gx + gw + 4.0f * ui, gy + gh - 5.0f * ui);

  // Port roof reference lines
  stroke(colExhaust);
  strokeWeight(1.0f);
  line(gx, gy + (exhaustRoofMM / STROKE_MM) * gh, gx + gw, gy + (exhaustRoofMM / STROKE_MM) * gh);
  stroke(colTransfer);
  line(gx, gy + (transferRoofMM / STROKE_MM) * gh, gx + gw, gy + (transferRoofMM / STROKE_MM) * gh);

  // Displacement curve x(θ)
  noFill();
  stroke(colInlet);
  strokeWeight(2.2f);
  beginShape();
  for (int d = 0; d <= 360; d += 3) {
    vertex(gx + (d / 360.0f) * gw, gy + (pistonTravelMM(d) / STROKE_MM) * gh);
  }
  endShape();

  // Velocity curve Vp(θ)
  noFill();
  stroke(colIgnition);
  strokeWeight(1.6f);
  beginShape();
  for (int d = 0; d <= 360; d += 3) {
    float v = pistonVelocityMS(d, simulatedRPM);
    vertex(gx + (d / 360.0f) * gw, gy + gh * 0.5f - (v / maxV) * (gh * 0.44f));
  }
  endShape();

  // Ignition / FVO line
  float trigX = gx + ((dieselMode ? fuelOpenDeg : ignitionDeg) / 360.0f) * gw;
  stroke(colIgnition);
  strokeWeight(1.2f);
  line(trigX, gy, trigX, gy + gh);

  // Live crank crosshair
  float cx = gx + (crankDeg / 360.0f) * gw;
  float cyTravel = gy + (pistonTravelMM(crankDeg) / STROKE_MM) * gh;
  float cyVel = gy + gh * 0.5f - (pistonVelocityMS(crankDeg, simulatedRPM) / maxV) * (gh * 0.44f);
  stroke(255, 255, 255, 195);
  strokeWeight(1.2f);
  line(cx, gy, cx, gy + gh);
  noStroke();
  fill(colInlet);
  ellipse(cx, cyTravel, 6.5f * ui, 6.5f * ui);
  fill(colIgnition);
  ellipse(cx, cyVel, 5.5f * ui, 5.5f * ui);

  // X-axis labels
  fill(colMuted);
  textAlign(CENTER, TOP);
  textSize(max(6, 6.8f * ui));
  for (int d = 0; d <= 360; d += 90) {
    String lbl = (d == 0 || d == 360) ? d + "° TDC" : (d == 180 ? "180° BDC" : d + "°");
    text(lbl, gx + (d / 360.0f) * gw, gy + gh + 3.0f * ui);
  }
}

void drawAngleBand(float gx, float gy, float gw, float gh, float sDeg, float eDeg, int c, int alphaVal) {
  float x1 = gx + (sDeg / 360.0f) * gw;
  float x2 = gx + (eDeg / 360.0f) * gw;
  if (x2 <= x1) return;
  noStroke();
  fill(red(c), green(c), blue(c), alphaVal);
  rect(x1, gy, x2 - x1, gh);
}

void drawAngleBandWrap(float gx, float gy, float gw, float gh, float sDeg, float eDeg, int c, int alphaVal) {
  float s = wrap360(sDeg);
  float e = wrap360(eDeg);
  if (s <= e) {
    drawAngleBand(gx, gy, gw, gh, s, e, c, alphaVal);
  } else {
    drawAngleBand(gx, gy, gw, gh, s, 360.0f, c, alphaVal);
    drawAngleBand(gx, gy, gw, gh, 0.0f, e, c, alphaVal);
  }
}

void drawCalibrationCard(float x, float y, float w, float h) {
  fill(colPanel);
  stroke(colBorder);
  strokeWeight(1.0f);
  rect(x, y, w, h, 7.0f * ui);

  fill(colText);
  textAlign(LEFT, TOP);
  textSize(max(8, 9.0f * ui));
  text("GEOMETRY & SIM RPM: " + nf(simulatedRPM, 1, 0), x + 10.0f * ui, y + 10.0f * ui);

  String[] rLbl = { "RPM -5", "RPM +5" };
  for (int i = 0; i < 2; i++) {
    fill(color(36, 70, 94));
    stroke(colInlet);
    strokeWeight(1.0f);
    rect(s4RpmX[i], s4RpmY[i], s4RpmW[i], s4RpmH[i], 4.0f * ui);
    fill(colText);
    textAlign(CENTER, CENTER);
    textSize(max(7, 7.5f * ui));
    text(rLbl[i], s4RpmX[i] + s4RpmW[i] * 0.5f, s4RpmY[i] + s4RpmH[i] * 0.5f);
  }

  float col1X = x + 10.0f * ui;
  float col2X = x + w * 0.52f;
  float cw = w * 0.44f;
  float ty = y + 36.0f * ui;
  float step = constrain((h - 62.0f * ui) / 3.0f, 13.0f * ui, 23.0f * ui);

  float meanSpeed = 2.0f * (STROKE_MM / 1000.0f) * simulatedRPM / 60.0f;

  drawTelemetryRow(col1X, ty + step * 0, cw, "Stroke / Skirt", nf(STROKE_MM, 1, 0) + " / " + nf(PISTON_HEIGHT_MM, 1, 0) + " mm", colText);
  drawTelemetryRow(col1X, ty + step * 1, cw, "Crank r / Rod l", nf(CRANK_RADIUS, 1, 0) + " / " + nf(CONNECTING_ROD_MM, 1, 0) + " mm", colText);
  drawTelemetryRow(col1X, ty + step * 2, cw, "Mean speed", nf(meanSpeed, 1, 3) + " m/s", colIgnition);

  drawTelemetryRow(col2X, ty + step * 0, cw, "L / R ratio", nf(CONNECTING_ROD_MM / CRANK_RADIUS, 1, 2), colInlet);
  drawTelemetryRow(col2X, ty + step * 1, cw, "Exhaust roof", nf(exhaustRoofMM, 1, 2) + " mm", colExhaust);
  drawTelemetryRow(col2X, ty + step * 2, cw, "Transfer roof", nf(transferRoofMM, 1, 2) + " mm", colTransfer);

  fill(colMuted);
  textAlign(LEFT, BOTTOM);
  textSize(max(6, 6.8f * ui));
  text("Lab method: Mount degree disc at TDC, rotate CW manually, sight port edge, tap MARK.", x + 10.0f * ui, y + h - 6.0f * ui);
}

void drawArrow2D(float x1, float y1, float x2, float y2, int c, float sw, float head) {
  stroke(c);
  strokeWeight(sw);
  line(x1, y1, x2, y2);
  float ang = atan2(y2 - y1, x2 - x1);
  line(x2, y2, x2 - cos(ang - 0.52f) * head, y2 - sin(ang - 0.52f) * head);
  line(x2, y2, x2 - cos(ang + 0.52f) * head, y2 - sin(ang + 0.52f) * head);
}

// ============================================================
// KINEMATICS, TIMING & MODE HELPERS
// ============================================================

float pistonTravelMM(float degs) {
  float a = radians(degs);
  float r = CRANK_RADIUS;
  float l = CONNECTING_ROD_MM;
  float underRoot = max(0.01f, l * l - r * r * sin(a) * sin(a));
  return r * (1.0f - cos(a)) + l - sqrt(underRoot);
}

float pistonTravelPixels(float degs, float crankR, float rodL) {
  float a = radians(degs);
  float sA = sin(a);
  float underRoot = max(0.01f, rodL * rodL - crankR * crankR * sA * sA);
  return crankR * (1.0f - cos(a)) + rodL - sqrt(underRoot);
}

float pistonVelocityMS(float degs, float rpm) {
  float a = radians(degs);
  float rM = CRANK_RADIUS / 1000.0f;
  float lM = CONNECTING_ROD_MM / 1000.0f;
  float omega = TWO_PI * rpm / 60.0f;
  float underRoot = max(0.00001f, lM * lM - rM * rM * sin(a) * sin(a));
  float dxDtheta = rM * sin(a) + (rM * rM * sin(a) * cos(a)) / sqrt(underRoot);
  return dxDtheta * omega;
}

float rodAngleDeg(float degs) {
  float ratio = constrain((CRANK_RADIUS / CONNECTING_ROD_MM) * sin(radians(degs)), -1.0f, 1.0f);
  return degrees(asin(ratio));
}

float angleFromPortRoof(float roofMM) {
  float h = constrain(roofMM, 0.0f, STROKE_MM);
  float lo = 0.0f;
  float hi = 180.0f;
  for (int i = 0; i < 45; i++) {
    float mid = (lo + hi) * 0.5f;
    if (pistonTravelMM(mid) < h) lo = mid;
    else hi = mid;
  }
  return (lo + hi) * 0.5f;
}

void updatePortGeometry() {
  exhaustRoofMM = pistonTravelMM(exhaustOpenDeg);
  transferRoofMM = pistonTravelMM(transferOpenDeg);
  float symInletDeg = max(40.0f, min(75.0f, inletCloseDeg));
  inletRoofMM = max(STROKE_MM + 0.5f, pistonTravelMM(symInletDeg) + PISTON_HEIGHT_MM);
}

void applyModeTiming(boolean isDiesel) {
  dieselMode = isDiesel;
  if (dieselMode) {
    fuelOpenDeg = 345.0f;
    fuelCloseDeg = 20.0f;
    exhaustOpenDeg = 120.0f;
    transferOpenDeg = 138.0f;
  } else {
    ignitionDeg = 342.5f;
    inletOpenDeg = 310.0f;
    inletCloseDeg = 50.0f;
    exhaustOpenDeg = 137.5f;
    transferOpenDeg = 145.0f;
  }
  selectedEvent = constrain(selectedEvent, 0, eventCount() - 1);
  updatePortGeometry();
  updateValidationFlag();
}

int eventCount() {
  return dieselMode ? 6 : 7;
}

String getEventName(int i) {
  return dieselMode ? EVENT_NAMES_CI[i] : EVENT_NAMES_SI[i];
}

String getEventTag(int i) {
  return dieselMode ? EVENT_TAGS_CI[i] : EVENT_TAGS_SI[i];
}

String getEventLong(int i) {
  return dieselMode ? EVENT_LONG_CI[i] : EVENT_LONG_SI[i];
}

float getRefAngle(int i) {
  return dieselMode ? REF_DEG_CI[i] : REF_DEG_SI[i];
}

float getMeasured(int i) {
  return dieselMode ? measuredCI[i] : measuredSI[i];
}

void setMeasured(int i, float v) {
  if (dieselMode) measuredCI[i] = v;
  else measuredSI[i] = v;
}

boolean isExhaustOpen(float deg) {
  return isBetween(deg, exhaustOpenDeg, wrap360(360.0f - exhaustOpenDeg));
}

boolean isTransferOpen(float deg) {
  return isBetween(deg, transferOpenDeg, wrap360(360.0f - transferOpenDeg));
}

boolean isInletOpen(float deg) {
  return isBetweenWrap(deg, inletOpenDeg, inletCloseDeg);
}

boolean isFuelOpen(float deg) {
  return isBetweenWrap(deg, fuelOpenDeg, fuelCloseDeg);
}

boolean isPowerOrIgnition(float deg) {
  float start = dieselMode ? fuelOpenDeg : ignitionDeg;
  return isBetweenWrap(deg, start, exhaustOpenDeg);
}

float getEventAngle(int i) {
  if (dieselMode) {
    if (i == 0) return wrap360(fuelOpenDeg);
    if (i == 1) return wrap360(fuelCloseDeg);
    if (i == 2) return wrap360(exhaustOpenDeg);
    if (i == 3) return wrap360(360.0f - exhaustOpenDeg);
    if (i == 4) return wrap360(transferOpenDeg);
    return wrap360(360.0f - transferOpenDeg);
  }
  if (i == 0) return wrap360(ignitionDeg);
  if (i == 1) return wrap360(inletOpenDeg);
  if (i == 2) return wrap360(inletCloseDeg);
  if (i == 3) return wrap360(exhaustOpenDeg);
  if (i == 4) return wrap360(360.0f - exhaustOpenDeg);
  if (i == 5) return wrap360(transferOpenDeg);
  return wrap360(360.0f - transferOpenDeg);
}

void setEventAngle(int i, float value) {
  float v = wrap360(value);
  if (dieselMode) {
    if (i == 0) fuelOpenDeg = constrain(v, 330.0f, 358.0f);
    else if (i == 1) fuelCloseDeg = constrain(v, 2.0f, 40.0f);
    else if (i == 2) exhaustOpenDeg = constrain(v, 95.0f, 168.0f);
    else if (i == 3) exhaustOpenDeg = constrain(360.0f - v, 95.0f, 168.0f);
    else if (i == 4) transferOpenDeg = constrain(v, 102.0f, 174.0f);
    else if (i == 5) transferOpenDeg = constrain(360.0f - v, 102.0f, 174.0f);
  } else {
    if (i == 0) ignitionDeg = constrain(v, 320.0f, 358.0f);
    else if (i == 1) {
      inletOpenDeg = constrain(v, 285.0f, 320.0f);
      inletCloseDeg = 360.0f - inletOpenDeg;
    } else if (i == 2) {
      inletCloseDeg = constrain(v, 40.0f, 75.0f);
      inletOpenDeg = 360.0f - inletCloseDeg;
    } else if (i == 3) exhaustOpenDeg = constrain(v, 95.0f, 168.0f);
    else if (i == 4) exhaustOpenDeg = constrain(360.0f - v, 95.0f, 168.0f);
    else if (i == 5) transferOpenDeg = constrain(v, 102.0f, 174.0f);
    else if (i == 6) transferOpenDeg = constrain(360.0f - v, 102.0f, 174.0f);
  }
  updatePortGeometry();
  updateValidationFlag();
}

String formatEventValue(int i) {
  float a = getEventAngle(i);
  if (dieselMode) {
    if (i == 0) return nf(360.0f - a, 1, 1) + " BTDC";
    if (i == 1) return nf(a, 1, 1) + " ATDC";
    if (i == 2 || i == 4) return nf(180.0f - a, 1, 1) + " BBDC";
    return nf(a - 180.0f, 1, 1) + " ABDC";
  }
  if (i == 0 || i == 1) return nf(360.0f - a, 1, 1) + " BTDC";
  if (i == 2) return nf(a, 1, 1) + " ATDC";
  if (i == 3 || i == 5) return nf(180.0f - a, 1, 1) + " BBDC";
  return nf(a - 180.0f, 1, 1) + " ABDC";
}

float getExhaustDuration() {
  return wrap360((360.0f - exhaustOpenDeg) - exhaustOpenDeg);
}

float getTransferDuration() {
  return wrap360((360.0f - transferOpenDeg) - transferOpenDeg);
}

float getInletDuration() {
  return wrap360(inletCloseDeg - inletOpenDeg);
}

float getFuelDuration() {
  return wrap360(fuelCloseDeg - fuelOpenDeg);
}

int measuredCount() {
  int c = 0;
  for (int i = 0; i < eventCount(); i++) {
    if (!Float.isNaN(getMeasured(i))) c++;
  }
  return c;
}

boolean allEventsMeasured() {
  return measuredCount() == eventCount();
}

float averageMeasurementError() {
  float total = 0.0f;
  int cnt = 0;
  for (int i = 0; i < eventCount(); i++) {
    float m = getMeasured(i);
    if (!Float.isNaN(m)) {
      total += abs(signedAngleError(m, getEventAngle(i)));
      cnt++;
    }
  }
  return cnt == 0 ? 0.0f : total / cnt;
}

void updateValidationFlag() {
  if (!allEventsMeasured()) {
    measurementValid = false;
    return;
  }
  for (int i = 0; i < eventCount(); i++) {
    if (abs(signedAngleError(getMeasured(i), getEventAngle(i))) > measurementTolerance) {
      measurementValid = false;
      return;
    }
  }
  measurementValid = true;
}

int eventColor(int i) {
  if (dieselMode) {
    if (i == 0 || i == 1) return colIgnition;
    if (i == 2 || i == 3) return colExhaust;
    return colTransfer;
  }
  if (i == 0) return colIgnition;
  if (i == 1 || i == 2) return colInlet;
  if (i == 3 || i == 4) return colExhaust;
  return colTransfer;
}

int stageColorByIndex(int s) {
  if (s == 0) return colInlet;
  if (s == 1) return colIgnition;
  if (s == 2) return colExhaust;
  return colTransfer;
}

int currentStageIndex(float a) {
  if (isTransferOpen(a)) return 3;
  if (isExhaustOpen(a)) return 2;
  float trig = dieselMode ? fuelOpenDeg : ignitionDeg;
  if (isBetweenWrap(a, 360.0f - exhaustOpenDeg, trig)) return 0;
  return 1;
}

String processName() {
  if (isBetween(crankDeg, exhaustOpenDeg, transferOpenDeg - 0.01f)) {
    return "BLOWDOWN / EXHAUST";
  }
  if (isTransferOpen(crankDeg)) {
    return "SCAVENGING";
  }
  if (crankDeg > 360.0f - transferOpenDeg && crankDeg < 360.0f - exhaustOpenDeg) {
    return "EXHAUST CLOSING";
  }
  float trig = dieselMode ? fuelOpenDeg : ignitionDeg;
  if (isBetweenWrap(crankDeg, 360.0f - exhaustOpenDeg, trig - 0.01f)) {
    return dieselMode ? "AIR COMPRESSION" : "COMPRESSION + SUCTION";
  }
  if (dieselMode && isFuelOpen(crankDeg)) {
    return "FUEL INJECTION";
  }
  if (!dieselMode && crankDeg >= ignitionDeg) {
    return "IGNITION / ADVANCE";
  }
  return "POWER / EXPANSION";
}

int stateColor() {
  String p = processName();
  if (p.indexOf("EXHAUST") >= 0 || p.indexOf("BLOWDOWN") >= 0) return colExhaust;
  if (p.indexOf("SCAVENGING") >= 0) return colTransfer;
  if (p.indexOf("COMPRESSION") >= 0) return colInlet;
  return colIgnition;
}

String tdcBdcLabel(float a) {
  if (a < 0.1f || a > 359.9f) return "TDC";
  if (abs(a - 180.0f) < 0.1f) return "BDC";
  if (a < 180.0f) return nf(a, 1, 1) + " ATDC";
  return nf(360.0f - a, 1, 1) + " BTDC";
}

boolean isBetween(float v, float s, float e) {
  return v >= s && v <= e;
}

boolean isBetweenWrap(float v, float s, float e) {
  v = wrap360(v);
  s = wrap360(s);
  e = wrap360(e);
  if (s <= e) return v >= s && v <= e;
  return v >= s || v <= e;
}

float signedAngleError(float m, float target) {
  return ((m - target + 540.0f) % 360.0f) - 180.0f;
}

float angularDistance(float a, float b) {
  return abs(signedAngleError(a, b));
}

float wrap360(float v) {
  float r = v % 360.0f;
  if (r < 0) r += 360.0f;
  return r;
}

boolean pointInRect(float px, float py, float rx, float ry, float rw, float rh) {
  return px >= rx && px <= rx + rw && py >= ry && py <= ry + rh;
}

// ============================================================
// TOUCHSCREEN & KEYBOARD INTERACTION
// ============================================================

void mousePressed() {
  lastPointerX = mouseX;
  lastPointerY = mouseY;
  draggingDial = false;
  dragging3D = false;
  draggingGraph = false;
  draggingGauge = false;

  // Header mode toggle
  if (pointInRect(mouseX, mouseY, modeBtnX, modeBtnY, modeBtnW, modeBtnH)) {
    applyModeTiming(!dieselMode);
    return;
  }

  // Header screen tabs
  for (int i = 0; i < TOTAL_SCREENS; i++) {
    if (pointInRect(mouseX, mouseY, tabX[i], tabY[i], tabW[i], tabH[i])) {
      currentScreen = i;
      return;
    }
  }

  // Bottom 10 control buttons
  for (int i = 0; i < 10; i++) {
    if (pointInRect(mouseX, mouseY, buttonX[i], buttonY[i], buttonW, buttonH)) {
      runButton(i);
      return;
    }
  }

  // Zoom controls on 3D screens
  if (currentScreen == 0 || currentScreen == 3) {
    for (int i = 0; i < 3; i++) {
      if (pointInRect(mouseX, mouseY, zoomBtnX[i], zoomBtnY[i], zoomBtnS, zoomBtnS)) {
        if (i == 0) viewZoom = max(0.65f, viewZoom - 0.14f);
        else if (i == 1) viewZoom = min(1.50f, viewZoom + 0.14f);
        else {
          viewYaw = -0.24f;
          viewPitch = 0.04f;
          viewZoom = 1.0f;
        }
        return;
      }
    }
  }

  // Screen-specific interactions
  if (currentScreen == 0) {
    float dxDial = mouseX - chartCX;
    float dyDial = mouseY - chartCY;
    float dialDist = sqrt(dxDial * dxDial + dyDial * dyDial);
    if (dialDist <= chartR + 18.0f * ui && dialDist >= chartR * 0.18f) {
      draggingDial = true;
      setCrankFromDial(mouseX, mouseY);
      return;
    }
    if (pointInRect(mouseX, mouseY, eventPanelX - 4.0f * ui, eventRowsTop, eventPanelW + 6.0f * ui, eventCount() * eventRowH)) {
      int idx = constrain((int) ((mouseY - eventRowsTop) / eventRowH), 0, eventCount() - 1);
      if (idx == selectedEvent) {
        running = false;
        crankDeg = getEventAngle(idx);
      } else {
        selectedEvent = idx;
      }
      return;
    }
    if (pointInRect(mouseX, mouseY, sceneX, sceneY, sceneW, sceneH)) {
      dragging3D = true;
      return;
    }
  } else if (currentScreen == 1) {
    if (pointInRect(mouseX, mouseY, s2LeftX + 6.0f * ui, s2TableTop, s2LeftW - 12.0f * ui, eventCount() * s2RowH)) {
      int idx = constrain((int) ((mouseY - s2TableTop) / s2RowH), 0, eventCount() - 1);
      if (idx == selectedEvent) {
        running = false;
        crankDeg = getEventAngle(idx);
      } else {
        selectedEvent = idx;
      }
      return;
    }
    for (int i = 0; i < 3; i++) {
      if (pointInRect(mouseX, mouseY, s2BtnX[i], s2BtnY[i], s2BtnW[i], s2BtnH[i])) {
        if (i == 0) {
          if (measurementTolerance < 0.7f) measurementTolerance = 1.0f;
          else if (measurementTolerance < 1.5f) measurementTolerance = 2.0f;
          else measurementTolerance = 0.5f;
          updateValidationFlag();
        } else if (i == 1) {
          fillDemoMeasurements();
        } else {
          clearCurrentMeasurements();
        }
        return;
      }
    }
  } else if (currentScreen == 2) {
    float[] jumpAngles = dieselMode ? STAGE_JUMP_CI : STAGE_JUMP_SI;
    for (int i = 0; i < 4; i++) {
      if (pointInRect(mouseX, mouseY, s3StageX[i], s3StageY[i], s3StageW[i], s3StageH[i])) {
        running = false;
        crankDeg = jumpAngles[i];
        return;
      }
    }
    if (pointInRect(mouseX, mouseY, s3GaugeX - 10.0f * ui, s3GaugeY, s3GaugeW + 20.0f * ui, s3GaugeH)) {
      draggingGauge = true;
      setCrankFromGauge(mouseY);
      return;
    }
  } else if (currentScreen == 3) {
    if (pointInRect(mouseX, mouseY, s4PlotX, s4PlotY, s4PlotW, s4PlotH)) {
      draggingGraph = true;
      setCrankFromGraph(mouseX);
      return;
    }
    if (pointInRect(mouseX, mouseY, s4RpmX[0], s4RpmY[0], s4RpmW[0], s4RpmH[0])) {
      simulatedRPM = max(5.0f, simulatedRPM - 5.0f);
      return;
    }
    if (pointInRect(mouseX, mouseY, s4RpmX[1], s4RpmY[1], s4RpmW[1], s4RpmH[1])) {
      simulatedRPM = min(180.0f, simulatedRPM + 5.0f);
      return;
    }
    if (pointInRect(mouseX, mouseY, s4EngX, s4EngY, s4EngW, s4EngH)) {
      dragging3D = true;
      return;
    }
  }
}

void mouseDragged() {
  if (draggingDial) {
    setCrankFromDial(mouseX, mouseY);
  } else if (draggingGraph) {
    setCrankFromGraph(mouseX);
  } else if (draggingGauge) {
    setCrankFromGauge(mouseY);
  } else if (dragging3D) {
    float dx = mouseX - lastPointerX;
    float dy = mouseY - lastPointerY;
    viewYaw += dx * 0.0085f;
    viewPitch = constrain(viewPitch - dy * 0.0065f, -0.58f, 0.58f);
  }
  lastPointerX = mouseX;
  lastPointerY = mouseY;
}

void mouseReleased() {
  draggingDial = false;
  dragging3D = false;
  draggingGraph = false;
  draggingGauge = false;
}

void setCrankFromDial(float px, float py) {
  crankDeg = wrap360(degrees(atan2(py - chartCY, px - chartCX)) + 90.0f);
  running = false;
}

void setCrankFromGraph(float px) {
  float frac = constrain((px - s4PlotX) / s4PlotW, 0.0f, 1.0f);
  crankDeg = wrap360(frac * 360.0f);
  running = false;
}

void setCrankFromGauge(float py) {
  float frac = constrain((py - s3GaugeY) / s3GaugeH, 0.0f, 1.0f);
  float targetMM = frac * STROKE_MM;
  float ang = angleFromPortRoof(targetMM);
  // Preserve current stroke side (downstroke 0..180 vs upstroke 180..360)
  crankDeg = (crankDeg <= 180.0f) ? ang : wrap360(360.0f - ang);
  running = false;
}

void keyPressed() {
  if (key == ' ') running = !running;
  else if (key == 'm' || key == 'M') {
    setMeasured(selectedEvent, crankDeg);
    updateValidationFlag();
  } else if (key == 't' || key == 'T') {
    applyModeTiming(!dieselMode);
  } else if (key == 'r' || key == 'R') {
    resetEngine();
  } else if (keyCode == RIGHT) {
    currentScreen = (currentScreen + 1) % TOTAL_SCREENS;
  } else if (keyCode == LEFT) {
    currentScreen = (currentScreen + TOTAL_SCREENS - 1) % TOTAL_SCREENS;
  } else if (keyCode == UP) {
    running = false;
    crankDeg = wrap360(crankDeg + 1.0f);
  } else if (keyCode == DOWN) {
    running = false;
    crankDeg = wrap360(crankDeg - 1.0f);
  }
}

void runButton(int index) {
  if (index == 0) {
    running = !running;
  } else if (index == 1) {
    selectedEvent = (selectedEvent + 1) % eventCount();
  } else if (index == 2) {
    setEventAngle(selectedEvent, getEventAngle(selectedEvent) - 1.0f);
  } else if (index == 3) {
    setEventAngle(selectedEvent, getEventAngle(selectedEvent) + 1.0f);
  } else if (index == 4) {
    currentScreen = (currentScreen + TOTAL_SCREENS - 1) % TOTAL_SCREENS;
  } else if (index == 5) {
    running = false;
    crankDeg = wrap360(crankDeg - 1.0f);
  } else if (index == 6) {
    running = false;
    crankDeg = wrap360(crankDeg + 1.0f);
  } else if (index == 7) {
    setMeasured(selectedEvent, crankDeg);
    updateValidationFlag();
  } else if (index == 8) {
    resetEngine();
  } else if (index == 9) {
    currentScreen = (currentScreen + 1) % TOTAL_SCREENS;
  }
}

void clearCurrentMeasurements() {
  for (int i = 0; i < eventCount(); i++) {
    setMeasured(i, Float.NaN);
  }
  measurementValid = false;
}

void fillDemoMeasurements() {
  for (int i = 0; i < eventCount(); i++) {
    setMeasured(i, wrap360(getEventAngle(i) + random(-0.85f, 0.85f)));
  }
  updateValidationFlag();
}

void clearAllMeasurements() {
  for (int i = 0; i < measuredSI.length; i++) measuredSI[i] = Float.NaN;
  for (int i = 0; i < measuredCI.length; i++) measuredCI[i] = Float.NaN;
  measurementValid = false;
}

void resetEngine() {
  applyModeTiming(dieselMode);
  clearCurrentMeasurements();
  crankDeg = 0.0f;
  simulatedRPM = 30.0f;
  viewYaw = -0.24f;
  viewPitch = 0.04f;
  viewZoom = 1.0f;
  selectedEvent = 0;
  running = true;
  initParticles();
}

// ============================================================
// END OF TWO-STROKE ENGINE LAB (APDE P3D)
// ============================================================
