// ============================================================================
// EX. NO: 8 - LOAD TEST ON FOUR STROKE PETROL ENGINE (3D APDE ANDROID APP)
// Complete 7-Screen Interactive P3D Simulation, Verification Audit,
// Dynamic Sample Calculations, Statistical Curve Fitting & 3D Graphs
// Compatible with APDE (Processing for Android) — Zero External Libraries
// ============================================================================

// --- Color Palette (Dark Engineering CAD Theme) ---
int C_BG      = 0xFF0A111F;
int C_PANEL   = 0xFF131F33;
int C_PANEL2  = 0xFF1B2B45;
int C_BORDER  = 0xFF2E476B;
int C_TEXT    = 0xFFEAF2FF;
int C_MUTED   = 0xFF93AACB;
int C_CYAN    = 0xFF22D3EE;
int C_AMBER   = 0xFFF59E0B;
int C_GREEN   = 0xFF10B981;
int C_CORAL   = 0xFFFB7185;
int C_PURPLE  = 0xFFA78BFA;
int C_BLUE    = 0xFF3B82F6;

// --- Responsive Virtual HUD Coordinate System (1280 x 720) ---
final float HUD_W = 1280.0;
final float HUD_H = 720.0;
float uiScale = 1.0, hudOx = 0.0, hudOy = 0.0;
float vmx = 0, vmy = 0;

// --- App Navigation & State ---
int curScreen = 0;
final int TOTAL_SCREENS = 7;
String[] screenTitles = {
  "1. Manual & Procedure",
  "2. 3D Animated Engine Rig",
  "3. Tables & Audit",
  "4. Live Calculations",
  "5. 2D Curve Fit & Willan's",
  "6. 3D Performance Graphs",
  "7. Result & Summary"
};

int selRow = 2;              // Default: Reading No. 3 (0-indexed = 2)
int tableMode = 0;           // 0 = Printed Textbook, 1 = Recomputed (Book W), 2 = Audited (|w1-w2|)
boolean useAuditedW = false; // Toggle dataset for curves/calcs/3D
boolean useWillanOLS = false;// False = Book FP (0.18 kW), True = OLS linear FP
float customFP = 0.18;       // Editable FP override when needed
int graph2DMode = 0;         // 0 = Specimen Curves, 1 = Willan's Line
int graph3DMode = 0;         // 0 = 3D Performance Ribbons, 1 = 3D BPxFP Surface
int procPage = 0;            // 0 = Aim/Req/Obs, 1 = Procedure 1-10, 2 = Procedure 11-18
int surfMetric = 0;          // 0 = Mechanical Eff, 1 = Indicated Thermal Eff

// --- Engine Animation State ---
boolean animPlaying = true;
float crankAngle = 0.0;      // 0..4*PI (2 full revolutions = 4-stroke cycle)
float fuelCol = 0.85;        // Burette animated petrol level
boolean valve1Open = true;
boolean valve2Open = true;
boolean buretteTest = false; // Closes Valve 1 to drain burette

// --- 3D Orbit Camera State ---
float camYaw = -0.35;
float camPitch = -0.25;
float camZoom = 1.0;
boolean autoOrbit = false;
boolean dragging3D = false;

// --- Raw Textbook Constants & Readings (Pages 90, 96, 97, 98) ---
double drumD_mm = 200.0;
double ropeD_mm = 8.0;
double drumD_m = 0.2;
double ropeD_m = 0.008;
double effRad = (drumD_m + ropeD_m) / 2.0; // 0.104 m
double fuelCC = 10.0;
double petrolSG = 0.78;      // gm/cc
double petrolCV = 43000.0;   // kJ/kg
double bookFP = 0.18;        // kW

int[] rawSlNo = {1, 2, 3, 4, 5};
double[] rawW1 = {0.0, 3.0, 4.0, 6.0, 8.0};
double[] rawW2 = {0.0, 0.75, 1.35, 1.85, 2.95};
double[] rawW_book = {0.0, 2.25, 3.65, 5.15, 6.05};
double[] rawW_audit = {0.0, 2.25, 2.65, 4.15, 5.05};
double[] rawN = {2576.0, 2500.0, 2442.0, 2388.0, 2350.0};
double[] rawT = {53.0, 47.0, 41.0, 35.0, 32.0};

// Printed Table Values (Page 98)
double[] prTFC = {0.529, 0.597, 0.684, 0.802, 0.877};
double[] prSFC = {0.0, 0.993, 0.718, 0.610, 0.577};
double[] prBP  = {0.0, 0.601, 0.952, 1.313, 1.518};
double[] prIP  = {0.180, 0.781, 1.132, 1.493, 1.698};
double[] prEtaM  = {0.0, 76.95, 84.10, 87.94, 89.40};
double[] prEtaBT = {0.0, 8.43, 11.65, 13.71, 14.49};
double[] prEtaIT = {2.85, 10.95, 13.86, 15.59, 16.21};

// Active Computed Arrays
double[] actW = new double[5];
double[] actTFC = new double[5];
double[] actBP = new double[5];
double[] actSFC = new double[5];
double[] actIP = new double[5];
double[] actEtaM = new double[5];
double[] actEtaBT = new double[5];
double[] actEtaIT = new double[5];

// Statistical Regression Models (live-computed)
double[] linTFC = new double[2];    // [intercept c, slope m]
double r2LinTFC = 0, rmseLinTFC = 0, fpFromOLS = 0;

double[] quadTFC = new double[3];   // [a0, a1, a2]
double r2QuadTFC = 0, rmseQuadTFC = 0;

double[] ratSFC = new double[2];    // SFC = a + b/BP -> [a, b]
double r2RatSFC = 0, rmseRatSFC = 0;

double[] quadEtaBT = new double[3]; // [a0, a1, a2]
double r2EtaBT = 0, rmseEtaBT = 0;

double[] quadEtaIT = new double[3]; // [a0, a1, a2]
double r2EtaIT = 0, rmseEtaIT = 0;

double r2EtaMPhys = 0, rmseEtaMPhys = 0;

// Particles for Intake & Exhaust Flow (Screen 2)
int MAX_PARTS = 26;
float[] pAge = new float[MAX_PARTS];
float[] pOff = new float[MAX_PARTS];

// Extracted Manual Text Arrays
String[] requirements = {
  "1. Four stroke petrol engine.",
  "2. Loading arrangement.",
  "3. Stop watch.",
  "4. Tachometer.",
  "5. Measuring tape."
};

String[] procedureSteps = {
  "1. Check the fuel level in the fuel tank.",
  "2. Check lubrication oil level in the crankcase.",
  "3. Release rope (or) belt free from brake drum to set no load condition.",
  "4. Open valve 1 and valve 2 to supply fuel from the fuel tank to the engine.",
  "5. Start the engine and allow running few minutes to attain steady condition.",
  "6. Then close valve 1 to stop fuel supply from fuel tank to the engine.",
  "7. Now fuel is supplied to the engine through burette. So fuel level in burette decreases.",
  "8. Note down time taken for 10cc of fuel consumption by stop watch and note it.",
  "9. After time taken, open valve 1 to supply fuel from tank to the engine.",
  "10. Ensure cooling water supply to brake drum before loading the engine.",
  "11. Apply required load on the loading device of the dynamometer.",
  "12. Allow the engine to run for few minutes to attain rated speed.",
  "13. Note the speed of the engine and w1 and w2.",
  "14. Close valve 1, note time taken for 10 cc fuel consumption at this load.",
  "15. Repeat the same steps for various loads.",
  "16. After taking readings, disengage the load from dynamometer.",
  "17. Stop the engine.",
  "18. Do the necessary calculations."
};

// ============================================================================
// LIFECYCLE
// ============================================================================
void settings() {
  fullScreen(P3D);
}

void setup() {
  orientation(LANDSCAPE);
  computeMetrics();
  for (int i = 0; i < MAX_PARTS; i++) {
    pAge[i] = random(1.0);
    pOff[i] = random(-1.0, 1.0);
  }
  recomputeAll();
}

void computeMetrics() {
  uiScale = min((float)width / HUD_W, (float)height / HUD_H);
  hudOx = ((float)width - HUD_W * uiScale) * 0.5;
  hudOy = ((float)height - HUD_H * uiScale) * 0.5;
}

// ============================================================================
// PHYSICS & STATISTICAL REGRESSION ENGINE (DOUBLE PRECISION)
// ============================================================================
void recomputeAll() {
  // First pass: TFC & BP
  for (int i = 0; i < 5; i++) {
    actW[i] = useAuditedW ? rawW_audit[i] : rawW_book[i];
    actTFC[i] = (fuelCC / rawT[i]) * petrolSG * (3600.0 / 1000.0);
    actBP[i] = (2.0 * Math.PI * rawN[i] * actW[i] * effRad * 9.81) / 60000.0;
  }

  // Fit Willan's Line (OLS Linear: TFC = c + m*BP)
  linTFC = fitPoly(actBP, actTFC, 1);
  r2LinTFC = calcPolyR2(actBP, actTFC, linTFC);
  rmseLinTFC = calcPolyRMSE(actBP, actTFC, linTFC);
  fpFromOLS = (Math.abs(linTFC[1]) > 1e-9) ? (linTFC[0] / linTFC[1]) : bookFP;

  // Choose active Friction Power
  double activeFP = useWillanOLS ? fpFromOLS : customFP;

  // Second pass: SFC, IP, Efficiencies
  for (int i = 0; i < 5; i++) {
    actSFC[i] = (actBP[i] > 1e-6) ? (actTFC[i] / actBP[i]) : Double.POSITIVE_INFINITY;
    actIP[i] = actBP[i] + activeFP;
    actEtaM[i] = (actIP[i] > 1e-6) ? ((actBP[i] / actIP[i]) * 100.0) : 0.0;
    actEtaBT[i] = ((3600.0 * actBP[i]) / (actTFC[i] * petrolCV)) * 100.0;
    actEtaIT[i] = ((3600.0 * actIP[i]) / (actTFC[i] * petrolCV)) * 100.0;
  }

  // Fit Quadratic TFC(BP)
  quadTFC = fitPoly(actBP, actTFC, 2);
  r2QuadTFC = calcPolyR2(actBP, actTFC, quadTFC);
  rmseQuadTFC = calcPolyRMSE(actBP, actTFC, quadTFC);

  // Fit Rational SFC(BP) = a + b / BP on loaded points (i = 1..4)
  double[] invBP = new double[4];
  double[] loadedSFC = new double[4];
  for (int i = 0; i < 4; i++) {
    invBP[i] = 1.0 / actBP[i + 1];
    loadedSFC[i] = actSFC[i + 1];
  }
  ratSFC = fitPoly(invBP, loadedSFC, 1); // SFC = ratSFC[0] + ratSFC[1]*(1/BP)
  r2RatSFC = calcPolyR2(invBP, loadedSFC, ratSFC);
  rmseRatSFC = calcPolyRMSE(invBP, loadedSFC, ratSFC);

  // Fit Quadratic Eta_BT & Eta_IT
  quadEtaBT = fitPoly(actBP, actEtaBT, 2);
  r2EtaBT = calcPolyR2(actBP, actEtaBT, quadEtaBT);
  rmseEtaBT = calcPolyRMSE(actBP, actEtaBT, quadEtaBT);

  quadEtaIT = fitPoly(actBP, actEtaIT, 2);
  r2EtaIT = calcPolyR2(actBP, actEtaIT, quadEtaIT);
  rmseEtaIT = calcPolyRMSE(actBP, actEtaIT, quadEtaIT);

  // Physical Eta_M model goodness-of-fit against active array
  double meanM = 0, ssTotM = 0, ssResM = 0;
  for (int i = 0; i < 5; i++) meanM += actEtaM[i];
  meanM /= 5.0;
  for (int i = 0; i < 5; i++) {
    double pred = (actBP[i] / (actBP[i] + activeFP)) * 100.0;
    ssResM += (actEtaM[i] - pred) * (actEtaM[i] - pred);
    ssTotM += (actEtaM[i] - meanM) * (actEtaM[i] - meanM);
  }
  r2EtaMPhys = (ssTotM > 1e-12) ? (1.0 - ssResM / ssTotM) : 1.0;
  rmseEtaMPhys = Math.sqrt(ssResM / 5.0);
}

double[] fitPoly(double[] xs, double[] ys, int deg) {
  int m = xs.length;
  int n = deg + 1;
  double[][] A = new double[n][n];
  double[] b = new double[n];
  for (int r = 0; r < n; r++) {
    for (int c = 0; c < n; c++) {
      double s = 0;
      for (int i = 0; i < m; i++) s += powD(xs[i], r + c);
      A[r][c] = s;
    }
    double sy = 0;
    for (int i = 0; i < m; i++) sy += powD(xs[i], r) * ys[i];
    b[r] = sy;
  }
  return solveLinearSystem(A, b);
}

double powD(double base, int exp) {
  double res = 1.0;
  for (int i = 0; i < exp; i++) res *= base;
  return res;
}

double evalPoly(double[] coef, double xv) {
  double res = 0;
  for (int i = 0; i < coef.length; i++) res += coef[i] * powD(xv, i);
  return res;
}

double calcPolyR2(double[] xs, double[] ys, double[] coef) {
  double mean = 0;
  for (int i = 0; i < ys.length; i++) mean += ys[i];
  mean /= ys.length;
  double ssTot = 0, ssRes = 0;
  for (int i = 0; i < ys.length; i++) {
    double err = ys[i] - evalPoly(coef, xs[i]);
    ssRes += err * err;
    ssTot += (ys[i] - mean) * (ys[i] - mean);
  }
  return (ssTot > 1e-12) ? (1.0 - ssRes / ssTot) : 1.0;
}

double calcPolyRMSE(double[] xs, double[] ys, double[] coef) {
  double ssRes = 0;
  for (int i = 0; i < ys.length; i++) {
    double err = ys[i] - evalPoly(coef, xs[i]);
    ssRes += err * err;
  }
  return Math.sqrt(ssRes / ys.length);
}

double[] solveLinearSystem(double[][] A, double[] b) {
  int n = b.length;
  double[][] M = new double[n][n + 1];
  for (int i = 0; i < n; i++) {
    for (int j = 0; j < n; j++) M[i][j] = A[i][j];
    M[i][n] = b[i];
  }
  for (int col = 0; col < n; col++) {
    int piv = col;
    for (int row = col + 1; row < n; row++) {
      if (Math.abs(M[row][col]) > Math.abs(M[piv][col])) piv = row;
    }
    double[] tmp = M[col];
    M[col] = M[piv];
    M[piv] = tmp;
    double div = M[col][col];
    if (Math.abs(div) < 1e-12) continue;
    for (int j = col; j <= n; j++) M[col][j] /= div;
    for (int row = 0; row < n; row++) {
      if (row != col) {
        double f = M[row][col];
        for (int j = col; j <= n; j++) M[row][j] -= f * M[col][j];
      }
    }
  }
  double[] out = new double[n];
  for (int i = 0; i < n; i++) out[i] = M[i][n];
  return out;
}

double activeFPVal() {
  return useWillanOLS ? fpFromOLS : customFP;
}

// ============================================================================
// MAIN RENDER LOOP
// ============================================================================
void draw() {
  if (abs((float)width / HUD_W - uiScale) > 0.01 && min((float)width/HUD_W, (float)height/HUD_H) != uiScale) {
    computeMetrics();
  }
  background(C_BG);

  // Update simulation clocks
  if (animPlaying) {
    float speedFactor = (float)(rawN[selRow] / 2500.0);
    crankAngle += 0.085 * speedFactor;
    if (crankAngle >= TWO_PI * 2.0) crankAngle -= TWO_PI * 2.0;

    float drainRate = (float)(actTFC[selRow] * 0.0018);
    if (buretteTest) {
      fuelCol -= drainRate;
      if (fuelCol < 0.12) fuelCol = 0.90;
    } else {
      fuelCol = lerp(fuelCol, 0.85, 0.04);
    }

    for (int i = 0; i < MAX_PARTS; i++) {
      pAge[i] += 0.022 * speedFactor;
      if (pAge[i] > 1.0) pAge[i] -= 1.0;
    }
  }
  if (autoOrbit && (curScreen == 1 || curScreen == 5) && !dragging3D) {
    camYaw += 0.006;
  }

  // Render 3D scene layers first when active
  if (curScreen == 1) {
    render3DEngineScene();
  } else if (curScreen == 5) {
    render3DGraphsScene();
  }

  // Render crisp 2D HUD / Overlay
  beginHUD();
  translate(hudOx, hudOy);
  scale(uiScale);

  drawTopBar();
  if (curScreen == 0) drawScreen0_Manual();
  else if (curScreen == 1) drawScreen1_EngineHUD();
  else if (curScreen == 2) drawScreen2_Tables();
  else if (curScreen == 3) drawScreen3_Calculations();
  else if (curScreen == 4) drawScreen4_Curves2D();
  else if (curScreen == 5) drawScreen5_Graphs3DHUD();
  else if (curScreen == 6) drawScreen6_Summary();

  drawBottomNav();
  endHUD();
}

void beginHUD() {
  hint(DISABLE_DEPTH_TEST);
  camera();
  perspective();
  noLights();
}

void endHUD() {
  hint(ENABLE_DEPTH_TEST);
}

// ============================================================================
// SHARED UI HELPERS
// ============================================================================
void drawTopBar() {
  fill(C_PANEL);
  noStroke();
  rect(0, 0, HUD_W, 56);
  stroke(C_BORDER);
  strokeWeight(1.5);
  line(0, 56, HUD_W, 56);

  fill(C_CYAN);
  textAlign(LEFT, CENTER);
  textSize(20);
  text("EX. NO: 8  |  " + screenTitles[curScreen], 22, 28);

  // Dataset badge button (top right)
  drawPillBtn(885, 11, 200, 34, useAuditedW ? "DATA: AUDITED W" : "DATA: BOOK W", useAuditedW ? C_AMBER : C_BLUE);
  drawPillBtn(1098, 11, 160, 34, useWillanOLS ? "FP: OLS (" + nf((float)fpFromOLS, 0, 2) + ")" : "FP: " + nf((float)customFP, 0, 2) + " kW", useWillanOLS ? C_PURPLE : C_GREEN);
}

void drawBottomNav() {
  fill(C_PANEL);
  noStroke();
  rect(0, HUD_H - 64, HUD_W, 64);
  stroke(C_BORDER);
  strokeWeight(1.5);
  line(0, HUD_H - 64, HUD_W, HUD_H - 64);

  // PREV button
  boolean hasPrev = curScreen > 0;
  drawBtn(22, HUD_H - 52, 160, 42, "◀  PREV", hasPrev ? C_PANEL2 : 0xFF101827, hasPrev ? C_CYAN : C_MUTED, hasPrev);

  // Screen Dots
  float startX = 430;
  float gap = 68;
  for (int i = 0; i < TOTAL_SCREENS; i++) {
    float cx = startX + i * gap;
    float cy = HUD_H - 32;
    boolean act = (i == curScreen);
    noStroke();
    fill(act ? C_CYAN : C_PANEL2);
    ellipse(cx, cy, act ? 32 : 24, act ? 32 : 24);
    if (!act) {
      stroke(C_BORDER);
      strokeWeight(1.5);
      noFill();
      ellipse(cx, cy, 24, 24);
    }
    fill(act ? 0xFF06101B : C_MUTED);
    textAlign(CENTER, CENTER);
    textSize(13);
    text("" + (i + 1), cx, cy - 1);
  }

  // NEXT button
  boolean hasNext = curScreen < TOTAL_SCREENS - 1;
  drawBtn(HUD_W - 182, HUD_H - 52, 160, 42, hasNext ? "NEXT  ▶" : "RESTART ↺", hasNext ? 0xFF0E7490 : C_PANEL2, 0xFFFFFFFF, true);
}

void drawCard(float cx, float cy, float cw, float ch, String title, int accentCol) {
  fill(C_PANEL);
  stroke(C_BORDER);
  strokeWeight(1.5);
  rect(cx, cy, cw, ch, 12);
  if (title.length() > 0) {
    fill(accentCol);
    noStroke();
    rect(cx, cy, cw, 34, 12, 12, 0, 0);
    fill(0xFF08121E);
    textAlign(LEFT, CENTER);
    textSize(15);
    text(title, cx + 14, cy + 17);
  }
}

void drawBtn(float bx, float by, float bw, float bh, String lbl, int bgCol, int txtCol, boolean active) {
  fill(bgCol);
  stroke(active ? C_BORDER : 0xFF1F2A3E);
  strokeWeight(1.5);
  rect(bx, by, bw, bh, 8);
  fill(txtCol);
  textAlign(CENTER, CENTER);
  textSize(15);
  text(lbl, bx + bw * 0.5, by + bh * 0.5 - 1);
}

void drawPillBtn(float bx, float by, float bw, float bh, String lbl, int strokeCol) {
  fill(C_PANEL2);
  stroke(strokeCol);
  strokeWeight(1.8);
  rect(bx, by, bw, bh, 17);
  fill(strokeCol);
  textAlign(CENTER, CENTER);
  textSize(13);
  text(lbl, bx + bw * 0.5, by + bh * 0.5 - 1);
}

boolean hitRect(float mx, float my, float rx, float ry, float rw, float rh) {
  return mx >= rx && mx <= rx + rw && my >= ry && my <= ry + rh;
}

// ============================================================================
// SCREEN 0: MANUAL, AIM, REQUIREMENTS, OBSERVATIONS & PROCEDURE
// ============================================================================
void drawScreen0_Manual() {
  // Sub-tabs
  drawBtn(26, 70, 260, 38, "AIM, REQ & CONSTANTS", procPage == 0 ? 0xFF0E7490 : C_PANEL2, C_TEXT, true);
  drawBtn(298, 70, 220, 38, "PROCEDURE (1 - 10)", procPage == 1 ? 0xFF0E7490 : C_PANEL2, C_TEXT, true);
  drawBtn(530, 70, 220, 38, "PROCEDURE (11 - 18)", procPage == 2 ? 0xFF0E7490 : C_PANEL2, C_TEXT, true);

  fill(C_MUTED);
  textAlign(RIGHT, CENTER);
  textSize(14);
  text("Thermal Engineering Lab  |  R. Chellapandian (Pages 88-98)", 1254, 89);

  if (procPage == 0) {
    drawCard(26, 122, 600, 126, "AIM — LOAD TEST (PERFORMANCE TEST)", C_CYAN);
    fill(C_TEXT);
    textAlign(LEFT, TOP);
    textSize(18);
    text("To conduct load test in order to determine various\nparameters of the given four stroke petrol engine.", 46, 172);

    drawCard(26, 266, 600, 240, "REQUIREMENTS", C_GREEN);
    fill(C_TEXT);
    textSize(17);
    for (int i = 0; i < requirements.length; i++) {
      text(requirements[i], 46, 314 + i * 34);
    }

    drawCard(648, 122, 606, 240, "ENGINE OBSERVATIONS & CONSTANTS", C_AMBER);
    fill(C_TEXT);
    textSize(16);
    float oy = 172;
    text("Brake drum diameter (D)  =  200 mm  =  0.200 m", 668, oy); oy += 32;
    text("Rope / Belt thickness (d)  =  8 mm    =  0.008 m", 668, oy); oy += 32;
    fill(C_CYAN);
    text("Effective radius Re = (D + d) / 2  =  0.104 m", 668, oy); oy += 36;
    fill(C_TEXT);
    text("Fuel volume (x) = 10 cc   |   Specific gravity (s) = 0.78 g/cc", 668, oy); oy += 32;
    text("Calorific Value (CV) = 43,000 kJ/kg   |   Book FP = 0.18 kW", 668, oy);

    drawCard(648, 378, 606, 128, "APP GUIDE & TOUCH CONTROLS", C_PURPLE);
    fill(C_MUTED);
    textSize(15);
    text("• Use NEXT / PREV or numbered circles below to switch all 7 screens.", 668, 424);
    text("• On 3D screens (2 & 6), drag finger to rotate camera & use +/- Zoom.", 668, 449);
    text("• Tap DATA & FP pills on the top bar anytime to compare Textbook vs Audited.", 668, 474);

    fill(C_TEXT);
    textAlign(LEFT, CENTER);
    textSize(14);
    drawCard(26, 524, 1228, 114, "KEY FORMULAS OVERVIEW (PAGE 90)", 0xFF38BDF8);
    fill(C_TEXT);
    textSize(14);
    text("1. TFC = (x / t) * s * (3600/1000) kg/hr     2. BP = (2*pi*N*W*Re*9.81) / 60000 kW     3. SFC = TFC / BP kg/kW-hr", 44, 578);
    text("4. FP = Willan's Line (or 10%-20% BP)      5. IP = BP + FP kW      6. eta_m = (BP/IP)*100     7. eta_BT & 8. eta_IT = (3600*P)/(TFC*CV)*100", 44, 608);
  } else if (procPage == 1) {
    drawCard(26, 122, 1228, 514, "PROCEDURE — STEPS 1 TO 10 (PAGE 89)", C_CYAN);
    textAlign(LEFT, TOP);
    textSize(18);
    for (int i = 0; i < 10; i++) {
      fill(i % 2 == 0 ? 0xFF17263D : C_PANEL);
      noStroke();
      rect(40, 168 + i * 45, 1200, 42, 6);
      fill(C_TEXT);
      text(procedureSteps[i], 56, 179 + i * 45);
    }
  } else {
    drawCard(26, 122, 1228, 514, "PROCEDURE — STEPS 11 TO 18 (PAGE 89) & RESULT", C_CYAN);
    textAlign(LEFT, TOP);
    textSize(18);
    for (int i = 10; i < 18; i++) {
      int idx = i - 10;
      fill(idx % 2 == 0 ? 0xFF17263D : C_PANEL);
      noStroke();
      rect(40, 168 + idx * 48, 1200, 44, 6);
      fill(C_TEXT);
      text(procedureSteps[i], 56, 180 + idx * 48);
    }
    fill(C_GREEN);
    textSize(16);
    text("SPECIMEN GRAPHS (Page 93):  1. BP vs SFC   |   2. BP vs eta_m   |   3. BP vs eta_BT   |   4. BP vs eta_IT", 56, 578);
    fill(C_MUTED);
    text("RESULT: Thus conducted load test on the four stroke petrol engine and various parameters are calculated.", 56, 606);
  }
}

// ============================================================================
// SCREEN 1: 3D ANIMATED FOUR-STROKE PETROL ENGINE TEST RIG
// ============================================================================
void render3DEngineScene() {
  hint(ENABLE_DEPTH_TEST);
  perspective(PI / 3.2, (float)width / height, 10.0, 6000.0);
  camera(0, -10, 740.0 / camZoom, 0, -10, 0, 0, 1, 0);

  ambientLight(90, 100, 120);
  directionalLight(220, 235, 255, -0.4, 0.7, -0.8);
  directionalLight(100, 140, 180, 0.8, -0.3, -0.4);

  pushMatrix();
  translate(-25, 18, 0);
  rotateX(camPitch);
  rotateY(camYaw);
  scale(uiScale * 0.96);

  // Base Floor Platform
  pushMatrix();
  translate(0, 175, 0);
  fill(0xFF1A2538);
  stroke(0xFF2B3F5E);
  strokeWeight(1);
  box(920, 18, 340);
  popMatrix();

  // Stroke identification (0..4*PI)
  int strokeIdx = int(crankAngle / PI) % 4; // 0:Intake, 1:Comp, 2:Power, 3:Exhaust
  float phase = crankAngle % PI;
  float inletLift = (strokeIdx == 0) ? sin(phase) * 16.0 : 0.0;
  float exhLift   = (strokeIdx == 3) ? sin(phase) * 16.0 : 0.0;
  boolean sparking = (strokeIdx == 2 && phase < 0.45);

  // --- 1. FUEL TANK (Petrol) [Left Rear] ---
  drawFuelSystem();

  // --- 2. CARBURETOR [Center-Left] ---
  pushMatrix();
  translate(-145, -72, 0);
  fill(0xFF475569);
  stroke(0xFF94A3B8);
  strokeWeight(1);
  box(58, 48, 44);
  // Air intake trumpet
  translate(0, 38, 0);
  fill(0xFF334155);
  drawCyl3D(12, 30, 14);
  // Air in flow arrow (cyan)
  translate(0, 24, 0);
  fill(C_CYAN);
  noStroke();
  drawCone3D(9, 18, 12, true);
  popMatrix();

  // Pipe: Fuel Valve 2 -> Carburetor
  stroke(C_AMBER);
  strokeWeight(5);
  noFill();
  beginShape();
  vertex(-240, -108, 0);
  vertex(-195, -108, 0);
  vertex(-195, -72, 0);
  vertex(-174, -72, 0);
  endShape();

  // Intake Pipe: Carburetor -> Cylinder Inlet Valve
  stroke(0xFF60A5FA);
  strokeWeight(10);
  beginShape();
  vertex(-116, -72, 0);
  vertex(-70, -72, 0);
  vertex(-70, -110, 0);
  vertex(-26, -110, 0);
  endShape();

  // Exhaust Pipe: Cylinder Exhaust Valve -> Right/Out
  stroke(0xFF64748B);
  strokeWeight(10);
  beginShape();
  vertex(26, -110, 0);
  vertex(82, -110, 0);
  vertex(82, -142, 0);
  vertex(138, -142, 0);
  endShape();
  noStroke();

  // --- 3. 4-STROKE ENGINE CYLINDER & SLIDER-CRANK [Center] ---
  float rCrank = 42.0;
  float lenRod = 108.0;
  float cyCenter = 70.0;
  float pinX = rCrank * sin(crankAngle);
  float pinY = cyCenter - rCrank * cos(crankAngle);
  float pisY = cyCenter - rCrank * cos(crankAngle) - sqrt(lenRod * lenRod - pinX * pinX);
  float rodAng = asin(-pinX / lenRod);

  // Cylinder Head Block
  pushMatrix();
  translate(0, -118, 0);
  fill(0xFF334155);
  stroke(0xFF64748B);
  strokeWeight(1);
  box(112, 34, 86);
  popMatrix();

  // Spark Plug (Center Top)
  pushMatrix();
  translate(0, -152, 0);
  fill(0xFFE2E8F0);
  noStroke();
  drawCyl3D(7, 36, 12);
  translate(0, -18, 0);
  fill(0xFF94A3B8);
  drawCyl3D(4, 14, 10);
  if (sparking) {
    translate(0, 62, 0);
    emissive(255, 255, 140);
    fill(0xFFFFFFFF);
    sphere(16);
    emissive(0);
  }
  popMatrix();

  // Inlet Valve (Left)
  pushMatrix();
  translate(-26, -118 + inletLift, 0);
  fill(C_CYAN);
  drawCyl3D(3.5, 42, 10);
  translate(0, 21, 0);
  drawCyl3D(14, 4, 14);
  popMatrix();

  // Exhaust Valve (Right)
  pushMatrix();
  translate(26, -118 + exhLift, 0);
  fill(C_CORAL);
  drawCyl3D(3.5, 42, 10);
  translate(0, 21, 0);
  drawCyl3D(14, 4, 14);
  popMatrix();

  // Combustion Chamber Gas (Translucent Color by Stroke!)
  float chamberTop = -100;
  float chamberH = max(8, (pisY - 14) - chamberTop);
  int gasCol = 0x9922D3EE; // Intake cyan
  if (strokeIdx == 0) gasCol = color(56, 189, 248, 125);
  else if (strokeIdx == 1) gasCol = color((int)lerp(56, 251, phase/PI), (int)lerp(189, 191, phase/PI), (int)lerp(248, 36, phase/PI), 155);
  else if (strokeIdx == 2) gasCol = color(255, (int)lerp(220, 90, phase/PI), (int)lerp(80, 20, phase/PI), 185);
  else gasCol = color(148, 163, 184, 115);
  pushMatrix();
  translate(0, chamberTop + chamberH * 0.5, 0);
  fill(gasCol);
  noStroke();
  drawCyl3D(38, chamberH, 22);
  popMatrix();

  // Translucent Cutaway Cylinder Liner
  pushMatrix();
  translate(0, -40, 0);
  fill(140, 175, 220, 48);
  stroke(0xFF475569);
  strokeWeight(1);
  drawCyl3D(45, 132, 24);
  popMatrix();

  // Piston
  pushMatrix();
  translate(0, pisY, 0);
  fill(0xFFCBD5E1);
  stroke(0xFF64748B);
  strokeWeight(1);
  drawCyl3D(39, 34, 22);
  // Piston rings
  fill(0xFF334155);
  translate(0, -10, 0); drawCyl3D(40.5, 3, 22);
  translate(0, 7, 0);   drawCyl3D(40.5, 3, 22);
  // Gudgeon pin
  translate(0, 6, 0);
  rotateX(HALF_PI);
  fill(0xFF94A3B8);
  drawCyl3D(6, 48, 12);
  popMatrix();

  // Connecting Rod (exact kinematics!)
  pushMatrix();
  translate(pinX, pinY, 0);
  rotateZ(rodAng);
  translate(0, -lenRod * 0.5, 0);
  fill(0xFFF59E0B);
  stroke(0xFF78350F);
  strokeWeight(1);
  box(11, lenRod, 12);
  popMatrix();

  // Crankshaft Disc / Web + Crankcase frame
  pushMatrix();
  translate(0, cyCenter, 0);
  // Main Crankshaft extending right to brake drum
  pushMatrix();
  translate(125, 0, 0);
  rotateZ(HALF_PI);
  fill(0xFF94A3B8);
  drawCyl3D(11, 250, 16);
  popMatrix();

  // Crank Disc
  rotateZ(crankAngle);
  pushMatrix();
  rotateX(HALF_PI);
  fill(0xFF475569);
  stroke(0xFF94A3B8);
  drawCyl3D(52, 16, 26);
  popMatrix();
  // Crankpin
  translate(0, -rCrank, 10);
  rotateX(HALF_PI);
  fill(0xFFFBBF24);
  drawCyl3D(8, 22, 12);
  popMatrix();

  // Flow particles (Air-Fuel on Intake, Smoke on Exhaust)
  noStroke();
  if (strokeIdx == 0) {
    fill(C_CYAN);
    for (int i = 0; i < MAX_PARTS; i++) {
      float t = pAge[i];
      float px = lerp(-112, -26, t);
      float py = lerp(-72, -108, max(0, (t - 0.55) / 0.45)) + pOff[i] * 5;
      pushMatrix(); translate(px, py, pOff[i] * 4); sphere(3.5); popMatrix();
    }
  } else if (strokeIdx == 3) {
    fill(0xFFCBD5E1);
    for (int i = 0; i < MAX_PARTS; i++) {
      float t = pAge[i];
      float px = lerp(26, 155, t);
      float py = lerp(-112, -144, min(1, t * 1.4)) + pOff[i] * 6;
      pushMatrix(); translate(px, py, pOff[i] * 5); sphere(4.5 + t * 4); popMatrix();
    }
  }

  // --- 4. ROPE BRAKE DRUM DYNAMOMETER [Right Side] ---
  drawDynamometer3D(cyCenter);

  popMatrix();
}

void drawFuelSystem() {
  // Fuel Tank Stand
  pushMatrix();
  translate(-360, 50, 0);
  fill(0xFF334155);
  box(10, 240, 10);
  popMatrix();

  // Fuel Tank (Petrol)
  pushMatrix();
  translate(-360, -82, 0);
  fill(0xFF334155);
  stroke(0xFF64748B);
  strokeWeight(1);
  box(108, 76, 68);
  // Amber petrol inside cutaway front window
  translate(0, 8, 35);
  fill(C_AMBER);
  noStroke();
  box(92, 48, 3);
  popMatrix();

  // Fuel Pipe Tank -> Valve 1 -> T -> Valve 2
  stroke(C_AMBER);
  strokeWeight(6);
  line(-306, -108, 0, -240, -108, 0);

  // Burette Vertical Glass Column
  pushMatrix();
  translate(-270, -40, 0);
  // Graduated petrol level inside
  float bMaxH = 120;
  float fillH = bMaxH * fuelCol;
  pushMatrix();
  translate(0, (bMaxH * 0.5) - fillH * 0.5, 0);
  fill(C_AMBER);
  noStroke();
  drawCyl3D(9, fillH, 14);
  popMatrix();
  // Glass tube outer shell
  fill(200, 235, 255, 65);
  stroke(0xFF93C5FD);
  strokeWeight(1);
  drawCyl3D(12, bMaxH + 8, 16);
  // Tick marks
  stroke(0xFFE0F2FE);
  for (int i = -4; i <= 4; i++) {
    line(-12, i * 13, 12, 12, i * 13, 12);
  }
  popMatrix();

  // Valve 1 (Tank cutoff — turns red when Burette Timing active!)
  pushMatrix();
  translate(-292, -108, 0);
  fill(buretteTest ? C_CORAL : C_GREEN);
  noStroke();
  drawCyl3D(11, 14, 14);
  rotateZ(buretteTest ? HALF_PI : 0);
  translate(0, -12, 0);
  box(26, 5, 6);
  popMatrix();

  // Valve 2 (Main engine valve)
  pushMatrix();
  translate(-240, -108, 0);
  fill(C_GREEN);
  noStroke();
  drawCyl3D(11, 14, 14);
  translate(0, -12, 0);
  box(26, 5, 6);
  popMatrix();
}

void drawDynamometer3D(float cyCenter) {
  float drumX = 250;
  float rDrum = 74;
  float loadFrac = (float)(actW[selRow] / 6.5);

  pushMatrix();
  translate(drumX, cyCenter, 0);

  // Rotating Brake Drum (D = 200 mm scaled)
  pushMatrix();
  rotateZ(crankAngle);
  rotateX(HALF_PI);
  fill(0xFF334155);
  stroke(0xFF94A3B8);
  strokeWeight(1);
  drawCyl3D(rDrum, 46, 30);
  // Spokes / visual spin markers
  fill(C_CYAN);
  noStroke();
  translate(0, 24, 0);
  for (int i = 0; i < 6; i++) {
    pushMatrix();
    rotateY(i * TWO_PI / 6.0);
    translate(rDrum * 0.62, 0, 0);
    box(24, 4, 8);
    popMatrix();
  }
  popMatrix();

  // Rope / Belt wrapping around top/sides of drum (d = 8 mm)
  stroke(0xFFD97706);
  strokeWeight(9);
  noFill();
  beginShape();
  for (int i = 0; i <= 24; i++) {
    float a = PI * i / 24.0;
    vertex(-cos(a) * (rDrum + 5), sin(a) * (rDrum + 5), 0);
  }
  endShape();
  // Vertical rope segments going UP to Loading Device & Spring Balance
  float leftTopY = -175;
  float rightTopY = -175;
  line(-(rDrum + 5), 0, 0, -(rDrum + 5), leftTopY, 0);
  line( (rDrum + 5), 0, 0,  (rDrum + 5), rightTopY, 0);

  // Overhead Dynamometer Mounting Frame Bar
  noStroke();
  fill(0xFF475569);
  pushMatrix(); translate(0, leftTopY - 22, 0); box(220, 14, 34); popMatrix();
  // Frame vertical posts back to floor
  pushMatrix(); translate(0, -10, -85); box(16, 340, 16); popMatrix();
  pushMatrix(); translate(0, -188, -42); box(16, 16, 86); popMatrix();

  // Left: Loading Device / Dead Weight Stack (w1/w2) + Lock Nut
  pushMatrix();
  translate(-(rDrum + 5), leftTopY + 34 + loadFrac * 24, 0);
  fill(0xFF94A3B8);
  drawCyl3D(10, 18, 12); // Lock nut above
  int numWeights = 1 + selRow;
  for (int w = 0; w < numWeights; w++) {
    translate(0, 11, 0);
    fill(0xFFE11D48);
    stroke(0xFF881337);
    strokeWeight(1);
    drawCyl3D(24, 9, 16);
  }
  popMatrix();

  // Right: Spring Balance Dial Gauge (W1/W2 reading needle!)
  pushMatrix();
  translate(rDrum + 5, rightTopY + 26, 0);
  rotateX(HALF_PI);
  fill(0xFFF8FAFC);
  stroke(0xFF0F172A);
  strokeWeight(2);
  drawCyl3D(26, 12, 20);
  // Gauge needle rotating with spring reading
  rotateX(-HALF_PI);
  translate(0, 0, 8);
  float needleAng = map((float)rawW2[selRow], 0, 3.2, -2.1, 2.1);
  rotateZ(needleAng);
  fill(C_CORAL);
  noStroke();
  box(3.5, 22, 3);
  popMatrix();

  popMatrix();
}

void drawCyl3D(float r, float h, int segs) {
  float hh = h * 0.5;
  beginShape(QUAD_STRIP);
  for (int i = 0; i <= segs; i++) {
    float a = TWO_PI * i / segs;
    float cx = cos(a) * r;
    float cz = sin(a) * r;
    normal(cos(a), 0, sin(a));
    vertex(cx, -hh, cz);
    vertex(cx, hh, cz);
  }
  endShape();
  beginShape(TRIANGLE_FAN);
  normal(0, -1, 0);
  vertex(0, -hh, 0);
  for (int i = 0; i <= segs; i++) {
    float a = TWO_PI * i / segs;
    vertex(cos(a) * r, -hh, sin(a) * r);
  }
  endShape();
  beginShape(TRIANGLE_FAN);
  normal(0, 1, 0);
  vertex(0, hh, 0);
  for (int i = 0; i <= segs; i++) {
    float a = TWO_PI * i / segs;
    vertex(cos(a) * r, hh, sin(a) * r);
  }
  endShape();
}

void drawCone3D(float r, float h, int segs, boolean pointUp) {
  float tipY = pointUp ? -h * 0.5 : h * 0.5;
  float baseY = pointUp ? h * 0.5 : -h * 0.5;
  beginShape(TRIANGLE_FAN);
  vertex(0, tipY, 0);
  for (int i = 0; i <= segs; i++) {
    float a = TWO_PI * i / segs;
    vertex(cos(a) * r, baseY, sin(a) * r);
  }
  endShape();
}

void drawScreen1_EngineHUD() {
  int strokeIdx = int(crankAngle / PI) % 4;
  String[] stNames = {"1. INTAKE (Air-Fuel)", "2. COMPRESSION", "3. POWER (Spark!)", "4. EXHAUST (Gases)"};
  int[] stCols = {C_CYAN, C_AMBER, C_CORAL, C_MUTED};

  // Top-left live stroke badge
  fill(C_PANEL);
  stroke(stCols[strokeIdx]);
  strokeWeight(2);
  rect(20, 68, 290, 44, 10);
  fill(stCols[strokeIdx]);
  textAlign(LEFT, CENTER);
  textSize(16);
  text(stNames[strokeIdx], 36, 90);

  // Schematic Legend hint
  fill(0xAA0A111F);
  noStroke();
  rect(20, 120, 290, 96, 10);
  fill(C_TEXT);
  textSize(13);
  text("Left: Fuel Tank → Valve 1 → Burette → Valve 2", 32, 140);
  text("Center: Carburetor → 4-Stroke Engine Cutaway", 32, 162);
  text("Right: Brake Drum (D=200mm), Belt (d=8mm)", 32, 184);
  text("Drag anywhere in 3D view to orbit 360°", 32, 204);

  // Right-side Live Telemetry HUD Card
  fill(0xCC131F33);
  stroke(C_BORDER);
  strokeWeight(1.5);
  rect(1002, 68, 258, 250, 12);
  fill(C_CYAN);
  textAlign(LEFT, CENTER);
  textSize(15);
  text("LIVE METRICS — LOAD #" + (selRow + 1), 1018, 92);
  stroke(C_BORDER);
  line(1018, 108, 1244, 108);

  textSize(14);
  fill(C_TEXT);
  text("Net Load (W) : " + nf((float)actW[selRow], 0, 2) + " kg", 1018, 130);
  text("Speed (N)       : " + nf((float)rawN[selRow], 0, 0) + " rpm", 1018, 152);
  text("Fuel Time (t)  : " + nf((float)rawT[selRow], 0, 0) + " s / 10cc", 1018, 174);
  text("TFC               : " + nf((float)actTFC[selRow], 0, 3) + " kg/hr", 1018, 196);
  fill(C_AMBER);
  text("BP / IP           : " + nf((float)actBP[selRow], 0, 3) + " / " + nf((float)actIP[selRow], 0, 3) + " kW", 1018, 220);
  fill(C_CORAL);
  text("SFC               : " + (Double.isInfinite(actSFC[selRow]) ? "∞ (No Load)" : nf((float)actSFC[selRow], 0, 3) + " kg/kWh"), 1018, 244);
  fill(C_GREEN);
  text("η_m / η_BT      : " + nf((float)actEtaM[selRow], 0, 1) + "% / " + nf((float)actEtaBT[selRow], 0, 1) + "%", 1018, 268);
  fill(C_PURPLE);
  text("η_IT               : " + nf((float)actEtaIT[selRow], 0, 2) + "%", 1018, 292);

  // Bottom Control Strip above nav bar
  fill(0xCC131F33);
  noStroke();
  rect(20, HUD_H - 122, 1240, 48, 10);

  // Load Step Selector (1..5)
  fill(C_MUTED);
  textAlign(LEFT, CENTER);
  textSize(14);
  text("LOAD:", 34, HUD_H - 98);
  for (int i = 0; i < 5; i++) {
    drawBtn(92 + i * 64, HUD_H - 115, 56, 34, "#" + (i + 1), selRow == i ? 0xFF0E7490 : C_PANEL2, C_TEXT, true);
  }
  drawBtn(430, HUD_H - 115, 130, 34, animPlaying ? "PAUSE ❚❚" : "PLAY ▶", C_PANEL2, C_CYAN, true);
  drawBtn(570, HUD_H - 115, 165, 34, buretteTest ? "V1: SHUT (DRAIN)" : "V1: OPEN (TANK)", buretteTest ? 0xFF9F1239 : 0xFF065F46, C_TEXT, true);
  drawBtn(746, HUD_H - 115, 145, 34, autoOrbit ? "ORBIT: ON" : "ORBIT: OFF", C_PANEL2, autoOrbit ? C_GREEN : C_MUTED, true);
  drawBtn(904, HUD_H - 115, 92, 34, "ZOOM -", C_PANEL2, C_TEXT, true);
  drawBtn(1004, HUD_H - 115, 92, 34, "ZOOM +", C_PANEL2, C_TEXT, true);
  drawBtn(1106, HUD_H - 115, 140, 34, "RESET VIEW", C_PANEL2, C_AMBER, true);
}

// ============================================================================
// SCREEN 2: COMPLETE EXTRACTED TABLES & VERIFICATION AUDIT
// ============================================================================
void drawScreen2_Tables() {
  // Mode toggles
  drawBtn(26, 68, 280, 38, "A. PRINTED MANUAL (P.98)", tableMode == 0 ? 0xFF0E7490 : C_PANEL2, C_TEXT, true);
  drawBtn(316, 68, 290, 38, "B. RECOMPUTED (BOOK W)", tableMode == 1 ? 0xFF0E7490 : C_PANEL2, C_TEXT, true);
  drawBtn(616, 68, 300, 38, "C. AUDITED W (|w1 - w2|)", tableMode == 2 ? 0xFFB45309 : C_PANEL2, C_TEXT, true);
  drawBtn(930, 68, 324, 38, "OPEN SELECTED IN CALC ▶", 0xFF065F46, C_TEXT, true);

  String[] headers = {"Sl", "w1 kg", "w2 kg", "W kg", "N rpm", "t sec", "TFC kg/h", "SFC", "BP kW", "IP kW", "η_m %", "η_BT %", "η_IT %"};
  float[] colW =     {44,   72,      72,      82,     82,      72,      108,        96,    98,      98,      104,     104,      106};
  float startX = 26;
  float ty = 122;

  // Header Row
  fill(0xFF1E3A5F);
  stroke(C_BORDER);
  rect(startX, ty, 1138, 42, 8, 8, 0, 0);
  fill(C_CYAN);
  textAlign(CENTER, CENTER);
  textSize(14);
  float cx = startX;
  for (int c = 0; c < headers.length; c++) {
    text(headers[c], cx + colW[c] * 0.5, ty + 21);
    cx += colW[c];
  }

  // Data Rows (Tap any row to select for Calculations!)
  for (int r = 0; r < 5; r++) {
    float ry = ty + 42 + r * 52;
    boolean isSel = (r == selRow);
    fill(isSel ? 0xFF1E3A52 : (r % 2 == 0 ? C_PANEL : 0xFF16243A));
    stroke(isSel ? C_CYAN : C_BORDER);
    strokeWeight(isSel ? 2.2 : 1);
    rect(startX, ry, 1138, 50);

    double wUse = (tableMode == 2) ? rawW_audit[r] : rawW_book[r];
    double tfcV = (tableMode == 0) ? prTFC[r] : ((fuelCC / rawT[r]) * petrolSG * 3.6);
    double bpV  = (tableMode == 0) ? prBP[r] : ((2.0 * Math.PI * rawN[r] * wUse * effRad * 9.81) / 60000.0);
    double sfcV = (tableMode == 0) ? prSFC[r] : ((bpV > 1e-6) ? tfcV / bpV : Double.POSITIVE_INFINITY);
    double fpU  = useWillanOLS ? fpFromOLS : customFP;
    double ipV  = (tableMode == 0) ? prIP[r] : (bpV + fpU);
    double emV  = (tableMode == 0) ? prEtaM[r] : ((ipV > 1e-6) ? (bpV / ipV) * 100.0 : 0.0);
    double ebtV = (tableMode == 0) ? prEtaBT[r] : ((3600.0 * bpV) / (tfcV * petrolCV) * 100.0);
    double eitV = (tableMode == 0) ? prEtaIT[r] : ((3600.0 * ipV) / (tfcV * petrolCV) * 100.0);

    String sfcStr = (tableMode == 0 && r == 0) ? "0*" : (Double.isInfinite(sfcV) ? "∞" : nf((float)sfcV, 0, 3));
    String[] vals = {
      "" + rawSlNo[r],
      nf((float)rawW1[r], 0, 0),
      nf((float)rawW2[r], 0, 2),
      nf((float)wUse, 0, 2),
      nf((float)rawN[r], 0, 0),
      nf((float)rawT[r], 0, 0),
      nf((float)tfcV, 0, 3),
      sfcStr,
      nf((float)bpV, 0, 3),
      nf((float)ipV, 0, 3),
      nf((float)emV, 0, 2),
      nf((float)ebtV, 0, 2),
      nf((float)eitV, 0, 2)
    };

    cx = startX;
    for (int c = 0; c < vals.length; c++) {
      boolean highlightErr = (c == 3 && r >= 2) || (c == 7 && r == 0 && tableMode == 0);
      fill(highlightErr ? C_AMBER : (isSel ? 0xFFFFFFFF : C_TEXT));
      textSize(14);
      text(vals[c], cx + colW[c] * 0.5, ry + 25);
      cx += colW[c];
    }
  }

  // Right indicator column hint
  fill(C_MUTED);
  textAlign(LEFT, CENTER);
  textSize(13);
  text("← Tap any\n   row to\n   inspect\n   step-by-\n   step math", 1174, 290);

  // Verification Audit Card below table
  drawCard(26, 446, 1228, 194, "MATHEMATICAL AUDIT & TEXTBOOK DISCREPANCY REPORT (PAGES 90, 96–98)", C_AMBER);
  textAlign(LEFT, TOP);
  textSize(15);
  fill(C_CORAL);
  text("1. Net Load Error (+1.00 kg borrow mistake on Rows 3–5):  Book lists W = 3.65, 5.15, 6.05 kg; actual |w1 - w2| = 2.65, 4.15, 5.05 kg.", 44, 492);
  fill(C_AMBER);
  text("2. Swapped Headers:  Manual labels w1 = spring balance (larger value) & w2 = loading device (smaller value) while writing W = w2 - w1.", 44, 520);
  fill(C_CYAN);
  text("3. Willan's Line vs Book FP:  Manual reads FP = 0.18 kW from a curved sketch; OLS linear fit gives FP = " + nf((float)fpFromOLS, 0, 2) + " kW (R² = " + nf((float)r2LinTFC, 0, 3) + ").", 44, 548);
  fill(C_TEXT);
  text("4. Minor Typos & Truncation:  *SFC at BP=0 is ∞ (not 0); CV printed as 'kJ/kg K' (should be kJ/kg); '200/1000 mm' means 200 mm = 0.2 m.", 44, 576);
  fill(C_GREEN);
  text("   Truncation: Book prints 0.529/0.684/0.877/1.313/1.518 (using pi=3.14); exact double values differ by <= 0.001 (Mode B).", 44, 604);
}

// ============================================================================
// SCREEN 3: DYNAMIC STEP-BY-STEP SAMPLE CALCULATIONS
// ============================================================================
void drawScreen3_Calculations() {
  // Reading selector pills
  fill(C_MUTED);
  textAlign(LEFT, CENTER);
  textSize(15);
  text("SELECT READING:", 26, 86);
  for (int i = 0; i < 5; i++) {
    drawBtn(176 + i * 112, 68, 102, 36, "Row #" + (i + 1) + (i == 2 ? " ★" : ""), selRow == i ? 0xFF0E7490 : C_PANEL2, C_TEXT, true);
  }
  drawBtn(766, 68, 120, 36, "FP -0.02", C_PANEL2, C_TEXT, true);
  drawBtn(894, 68, 120, 36, "FP +0.02", C_PANEL2, C_TEXT, true);
  drawBtn(1024, 68, 230, 36, "SET 15% OF MAX BP", C_PANEL2, C_GREEN, true);

  double W = actW[selRow];
  double N = rawN[selRow];
  double t = rawT[selRow];
  double fp = activeFPVal();
  double tfc = actTFC[selRow];
  double bp = actBP[selRow];
  double sfc = actSFC[selRow];
  double ip = actIP[selRow];
  double em = actEtaM[selRow];
  double ebt = actEtaBT[selRow];
  double eit = actEtaIT[selRow];

  // Left Column (Steps 1–4)
  drawCard(26, 118, 604, 520, "STEPS 1 TO 4 — READING NO. " + (selRow + 1) + "  (★ = MANUAL SAMPLE)", C_CYAN);
  textAlign(LEFT, TOP);
  float lx = 44, ly = 166;
  fill(C_MUTED); textSize(14);
  text("D = 0.2 m,  d = 0.008 m  →  Re = (0.2 + 0.008)/2 = 0.104 m  |  W = " + nf((float)W, 0, 2) + " kg  |  N = " + nf((float)N, 0, 0) + " rpm", lx, ly); ly += 32;

  fill(C_CYAN); textSize(16); text("1. Total Fuel Consumption (TFC):", lx, ly); ly += 24;
  fill(C_TEXT); textSize(15);
  text("TFC = (x / t) × s × (3600 / 1000)", lx, ly); ly += 22;
  text("     = (10 / " + nf((float)t, 0, 0) + ") × 0.78 × 3.6 = " + nf((float)tfc, 0, 4) + " kg/hr", lx, ly); ly += 22;
  fill(C_GREEN); text("Manual p.98 value: " + nf((float)prTFC[selRow], 0, 3) + " kg/hr", lx, ly); ly += 38;

  fill(C_CYAN); textSize(16); text("2. Brake Power (BP):", lx, ly); ly += 24;
  fill(C_TEXT); textSize(15);
  text("BP = (2π × N × W × Re × 9.81) / 60,000", lx, ly); ly += 22;
  text("    = (2π × " + nf((float)N, 0, 0) + " × " + nf((float)W, 0, 2) + " × 0.104 × 9.81) / 60000", lx, ly); ly += 22;
  text("    = " + nf((float)bp, 0, 4) + " kW", lx, ly); ly += 22;
  fill(C_GREEN); text("Manual p.98 value: " + nf((float)prBP[selRow], 0, 3) + " kW", lx, ly); ly += 38;

  fill(C_CYAN); textSize(16); text("3. Specific Fuel Consumption (SFC):", lx, ly); ly += 24;
  fill(C_TEXT); textSize(15);
  if (bp < 1e-6) {
    fill(C_CORAL);
    text("SFC = TFC / 0  →  Undefined (∞) at No Load", lx, ly); ly += 22;
    fill(C_MUTED); text("(Manual prints '0' as placeholder)", lx, ly); ly += 38;
  } else {
    text("SFC = TFC / BP = " + nf((float)tfc, 0, 3) + " / " + nf((float)bp, 0, 3) + " = " + nf((float)sfc, 0, 4) + " kg/kW-hr", lx, ly); ly += 22;
    fill(C_GREEN); text("Manual p.98 value: " + nf((float)prSFC[selRow], 0, 3) + " kg/kW-hr", lx, ly); ly += 38;
  }

  fill(C_CYAN); textSize(16); text("4. Friction Power (FP):", lx, ly); ly += 24;
  fill(C_TEXT); textSize(15);
  text("Active FP = " + nf((float)fp, 0, 3) + " kW  [" + (useWillanOLS ? "OLS Linear Willan's Line" : "Textbook / Manual Slider") + "]", lx, ly); ly += 22;
  fill(C_AMBER);
  text("Check: Book Willan's FP = 0.180 kW | OLS Linear FP = " + nf((float)fpFromOLS, 0, 3) + " kW", lx, ly);

  // Right Column (Steps 5–8)
  drawCard(648, 118, 606, 520, "STEPS 5 TO 8 — POWER & EFFICIENCIES", C_GREEN);
  float rx = 668, ry = 168;

  fill(C_GREEN); textSize(16); text("5. Indicated Power (IP):", rx, ry); ry += 26;
  fill(C_TEXT); textSize(15);
  text("IP = BP + FP = " + nf((float)bp, 0, 3) + " + " + nf((float)fp, 0, 3) + " = " + nf((float)ip, 0, 4) + " kW", rx, ry); ry += 22;
  fill(C_AMBER); text("Manual p.98 value: " + nf((float)prIP[selRow], 0, 3) + " kW", rx, ry); ry += 42;

  fill(C_GREEN); textSize(16); text("6. Mechanical Efficiency (η_m):", rx, ry); ry += 26;
  fill(C_TEXT); textSize(15);
  text("η_m = (BP / IP) × 100 = (" + nf((float)bp, 0, 3) + " / " + nf((float)ip, 0, 3) + ") × 100", rx, ry); ry += 22;
  text("      = " + nf((float)em, 0, 2) + " %", rx, ry); ry += 22;
  fill(C_AMBER); text("Manual p.98 value: " + nf((float)prEtaM[selRow], 0, 2) + " %", rx, ry); ry += 42;

  fill(C_GREEN); textSize(16); text("7. Brake Thermal Efficiency (η_BT):", rx, ry); ry += 26;
  fill(C_TEXT); textSize(15);
  text("η_BT = [ (3600 × BP) / (TFC × CV) ] × 100    (CV = 43,000 kJ/kg)", rx, ry); ry += 22;
  text("       = [ (3600 × " + nf((float)bp, 0, 3) + ") / (" + nf((float)tfc, 0, 3) + " × 43000) ] × 100 = " + nf((float)ebt, 0, 2) + " %", rx, ry); ry += 22;
  fill(C_AMBER); text("Manual p.98 value: " + nf((float)prEtaBT[selRow], 0, 2) + " %", rx, ry); ry += 42;

  fill(C_GREEN); textSize(16); text("8. Indicated Thermal Efficiency (η_IT):", rx, ry); ry += 26;
  fill(C_TEXT); textSize(15);
  text("η_IT = [ (3600 × IP) / (TFC × CV) ] × 100", rx, ry); ry += 22;
  text("       = [ (3600 × " + nf((float)ip, 0, 3) + ") / (" + nf((float)tfc, 0, 3) + " × 43000) ] × 100 = " + nf((float)eit, 0, 2) + " %", rx, ry); ry += 22;
  fill(C_AMBER); text("Manual p.98 value: " + nf((float)prEtaIT[selRow], 0, 2) + " %  (p.97 sample: 13.855%)", rx, ry);
}

// ============================================================================
// SCREEN 4: 2D STATISTICAL CURVE FITTING & WILLAN'S LINE
// ============================================================================
void drawScreen4_Curves2D() {
  drawBtn(26, 68, 300, 38, "SPECIMEN CURVES (BP vs η & SFC)", graph2DMode == 0 ? 0xFF0E7490 : C_PANEL2, C_TEXT, true);
  drawBtn(338, 68, 300, 38, "WILLAN'S LINE (BP vs TFC)", graph2DMode == 1 ? 0xFF0E7490 : C_PANEL2, C_TEXT, true);

  fill(C_MUTED);
  textAlign(RIGHT, CENTER);
  textSize(14);
  text("Dataset: " + (useAuditedW ? "AUDITED W (Corrected)" : "TEXTBOOK W") + "  |  FP = " + nf((float)activeFPVal(), 0, 3) + " kW", 1254, 87);

  if (graph2DMode == 0) drawSpecimenCurves2D();
  else drawWillansLine2D();
}

void drawSpecimenCurves2D() {
  float gx = 92, gy = 132, gw = 735, gh = 458;
  drawCard(26, 118, 825, 518, "", C_CYAN);

  // Axes & Grid
  float xMax = (float)Math.max(1.70, actBP[4] * 1.12);
  float yEffMax = 100.0;
  float ySfcMax = 1.25;

  stroke(0xFF1F3350);
  strokeWeight(1);
  for (int i = 0; i <= 5; i++) {
    float xx = gx + gw * i / 5.0;
    line(xx, gy, xx, gy + gh);
    float yy = gy + gh * i / 5.0;
    line(gx, yy, gx + gw, yy);
  }
  stroke(0xFF94A3B8);
  strokeWeight(2);
  line(gx, gy + gh, gx + gw, gy + gh); // X
  line(gx, gy, gx, gy + gh);           // Y Left (Efficiency)
  stroke(C_CORAL);
  line(gx + gw, gy, gx + gw, gy + gh); // Y Right (SFC)

  // Ticks
  fill(C_MUTED);
  textSize(12);
  textAlign(CENTER, TOP);
  for (int i = 0; i <= 5; i++) text(nf(xMax * i / 5.0, 0, 2), gx + gw * i / 5.0, gy + gh + 8);
  fill(C_CYAN);
  textSize(14);
  text("Brake Power, BP (kW)  →", gx + gw * 0.5, gy + gh + 28);

  fill(C_MUTED);
  textAlign(RIGHT, CENTER);
  textSize(12);
  for (int i = 0; i <= 5; i++) text("" + (int)(yEffMax * (5 - i) / 5.0), gx - 10, gy + gh * i / 5.0);

  fill(C_CORAL);
  textAlign(LEFT, CENTER);
  for (int i = 0; i <= 5; i++) text(nf(ySfcMax * (5 - i) / 5.0, 0, 2), gx + gw + 8, gy + gh * i / 5.0);

  // Plot Curves
  // 1. Mechanical Eff (exact physical BP / (BP + FP) * 100)
  noFill(); stroke(C_GREEN); strokeWeight(3);
  beginShape();
  double fp = activeFPVal();
  for (int s = 0; s <= 70; s++) {
    double bx = xMax * s / 70.0;
    double py = (bx / (bx + fp)) * 100.0;
    vertex(gx + map((float)bx, 0, xMax, 0, gw), gy + map((float)constrain((float)py, 0, 100), 0, yEffMax, gh, 0));
  }
  endShape();

  // 2. Indicated Thermal Eff (Quadratic OLS)
  stroke(C_PURPLE); strokeWeight(3);
  beginShape();
  for (int s = 0; s <= 70; s++) {
    double bx = xMax * s / 70.0;
    double py = evalPoly(quadEtaIT, bx);
    vertex(gx + map((float)bx, 0, xMax, 0, gw), gy + map((float)constrain((float)py, 0, 100), 0, yEffMax, gh, 0));
  }
  endShape();

  // 3. Brake Thermal Eff (Quadratic OLS)
  stroke(C_CYAN); strokeWeight(3);
  beginShape();
  for (int s = 0; s <= 70; s++) {
    double bx = xMax * s / 70.0;
    double py = evalPoly(quadEtaBT, bx);
    vertex(gx + map((float)bx, 0, xMax, 0, gw), gy + map((float)constrain((float)py, 0, 100), 0, yEffMax, gh, 0));
  }
  endShape();

  // 4. SFC Rational Fit (a + b / BP)
  stroke(C_CORAL); strokeWeight(3);
  beginShape();
  double minSfcX = max(0.32, (float)actBP[1] * 0.72);
  for (int s = 0; s <= 70; s++) {
    double bx = lerp((float)minSfcX, xMax, s / 70.0);
    double py = ratSFC[0] + ratSFC[1] / bx;
    if (py <= ySfcMax && py >= 0) {
      vertex(gx + map((float)bx, 0, xMax, 0, gw), gy + map((float)py, 0, ySfcMax, gh, 0));
    }
  }
  endShape();

  // Plot actual measured dots
  noStroke();
  for (int i = 0; i < 5; i++) {
    float px = gx + map((float)actBP[i], 0, xMax, 0, gw);
    fill(C_GREEN);  ellipse(px, gy + map((float)actEtaM[i], 0, yEffMax, gh, 0), 10, 10);
    fill(C_PURPLE); ellipse(px, gy + map((float)actEtaIT[i], 0, yEffMax, gh, 0), 10, 10);
    fill(C_CYAN);   ellipse(px, gy + map((float)actEtaBT[i], 0, yEffMax, gh, 0), 10, 10);
    if (i > 0) {
      fill(C_CORAL); ellipse(px, gy + map(constrain((float)actSFC[i], 0, ySfcMax), 0, ySfcMax, gh, 0), 10, 10);
    }
  }

  // Right Panel: Statistical Equations & R^2
  drawCard(868, 118, 386, 518, "FITTED MODELS & GOODNESS (R²)", C_GREEN);
  textAlign(LEFT, TOP);
  float tx = 886, ty = 166;

  fill(C_GREEN); textSize(15); text("● η_m  [Exact Physical Model]", tx, ty); ty += 22;
  fill(C_TEXT); textSize(13);
  text("η_m = 100 · BP / (BP + " + nf((float)fp, 0, 3) + ")", tx, ty); ty += 20;
  fill(C_MUTED); text("R² = " + nf((float)r2EtaMPhys, 0, 4) + "   RMSE = " + nf((float)rmseEtaMPhys, 0, 3) + "%", tx, ty); ty += 38;

  fill(C_PURPLE); textSize(15); text("● η_IT  [Quadratic OLS Fit]", tx, ty); ty += 22;
  fill(C_TEXT); textSize(13);
  text("y = " + nf((float)quadEtaIT[2], 0, 2) + "x² + " + nf((float)quadEtaIT[1], 0, 2) + "x + " + nf((float)quadEtaIT[0], 0, 2), tx, ty); ty += 20;
  fill(C_MUTED); text("R² = " + nf((float)r2EtaIT, 0, 4) + "   RMSE = " + nf((float)rmseEtaIT, 0, 3) + "%", tx, ty); ty += 38;

  fill(C_CYAN); textSize(15); text("● η_BT  [Quadratic OLS Fit]", tx, ty); ty += 22;
  fill(C_TEXT); textSize(13);
  text("y = " + nf((float)quadEtaBT[2], 0, 2) + "x² + " + nf((float)quadEtaBT[1], 0, 2) + "x + " + nf((float)quadEtaBT[0], 0, 2), tx, ty); ty += 20;
  fill(C_MUTED); text("R² = " + nf((float)r2EtaBT, 0, 4) + "   RMSE = " + nf((float)rmseEtaBT, 0, 3) + "%", tx, ty); ty += 38;

  fill(C_CORAL); textSize(15); text("● SFC  [Rational Model, Right Y]", tx, ty); ty += 22;
  fill(C_TEXT); textSize(13);
  text("SFC = " + nf((float)ratSFC[0], 0, 3) + " + (" + nf((float)ratSFC[1], 0, 3) + " / BP)", tx, ty); ty += 20;
  fill(C_MUTED); text("R² = " + nf((float)r2RatSFC, 0, 4) + "   RMSE = " + nf((float)rmseRatSFC, 0, 3), tx, ty); ty += 42;

  fill(0xFF1A2B46); noStroke(); rect(tx - 6, ty, 358, 92, 8);
  fill(C_AMBER); textSize(13); text("STATISTICAL NOTE:", tx + 6, ty + 10);
  fill(C_TEXT); textSize(12);
  text("All curves are solved live using double-precision", tx + 6, ty + 32);
  text("normal equations (XᵀX)β = Xᵀy with partial pivoting.", tx + 6, ty + 50);
  text("Toggle DATA/FP in top bar to see live refits!", tx + 6, ty + 68);
}

void drawWillansLine2D() {
  drawCard(26, 118, 825, 518, "", C_AMBER);
  float gx = 92, gy = 136, gw = 735, gh = 446;

  float xMin = -(float)Math.min(2.6, Math.max(0.6, fpFromOLS * 1.15));
  float xMax = (float)Math.max(1.70, actBP[4] * 1.12);
  float yMax = 1.05;

  stroke(0xFF1F3350); strokeWeight(1);
  for (int i = 0; i <= 6; i++) {
    float xx = gx + gw * i / 6.0; line(xx, gy, xx, gy + gh);
    float yy = gy + gh * i / 5.0; line(gx, yy, gx + gw, yy);
  }

  // Axes
  float xZero = gx + map(0, xMin, xMax, 0, gw);
  stroke(0xFF94A3B8); strokeWeight(2);
  line(gx, gy + gh, gx + gw, gy + gh);
  line(xZero, gy, xZero, gy + gh);

  fill(C_MUTED); textSize(12); textAlign(CENTER, TOP);
  for (int i = 0; i <= 6; i++) text(nf(lerp(xMin, xMax, i / 6.0), 0, 2), gx + gw * i / 6.0, gy + gh + 8);
  fill(C_AMBER); textSize(14); text("Brake Power, BP (kW)  [Left of 0 = Friction Power]", gx + gw * 0.5, gy + gh + 28);

  fill(C_MUTED); textAlign(RIGHT, CENTER); textSize(12);
  for (int i = 0; i <= 5; i++) text(nf(yMax * (5 - i) / 5.0, 0, 2), gx - 10, gy + gh * i / 5.0);

  // OLS Linear Willan's Line extrapolated to y = 0
  stroke(C_PURPLE); strokeWeight(3);
  line(gx + map((float)(-fpFromOLS), xMin, xMax, 0, gw), gy + gh,
       gx + map(xMax, xMin, xMax, 0, gw), gy + map((float)evalPoly(linTFC, xMax), 0, yMax, gh, 0));

  // Quadratic Trend Curve (measured range)
  noFill(); stroke(C_CYAN); strokeWeight(3);
  beginShape();
  for (int s = 0; s <= 60; s++) {
    double bx = xMax * s / 60.0;
    double py = evalPoly(quadTFC, bx);
    if (py >= 0 && py <= yMax) {
      vertex(gx + map((float)bx, xMin, xMax, 0, gw), gy + map((float)py, 0, yMax, gh, 0));
    }
  }
  endShape();

  // Manual FP = -0.18 kW reference line segment from (0, TFC0) down to (-0.18, 0)
  stroke(C_GREEN); strokeWeight(2.5);
  line(gx + map(-0.18, xMin, xMax, 0, gw), gy + gh, xZero, gy + map((float)actTFC[0], 0, yMax, gh, 0));

  // Intercept markers
  noStroke();
  fill(C_GREEN); ellipse(gx + map(-0.18, xMin, xMax, 0, gw), gy + gh, 12, 12);
  fill(C_PURPLE); ellipse(gx + map((float)(-fpFromOLS), xMin, xMax, 0, gw), gy + gh, 12, 12);

  // Data points
  for (int i = 0; i < 5; i++) {
    float px = gx + map((float)actBP[i], xMin, xMax, 0, gw);
    float py = gy + map((float)actTFC[i], 0, yMax, gh, 0);
    fill(C_AMBER); ellipse(px, py, 12, 12);
  }

  // Right Info Card
  drawCard(868, 118, 386, 518, "WILLAN'S LINE ANALYSIS", C_AMBER);
  textAlign(LEFT, TOP);
  float tx = 886, ty = 166;
  fill(C_PURPLE); textSize(15); text("● Linear OLS Extrapolation", tx, ty); ty += 24;
  fill(C_TEXT); textSize(13);
  text("TFC = " + nf((float)linTFC[1], 0, 3) + "·BP + " + nf((float)linTFC[0], 0, 3), tx, ty); ty += 22;
  text("R² = " + nf((float)r2LinTFC, 0, 4) + "  |  RMSE = " + nf((float)rmseLinTFC, 0, 4), tx, ty); ty += 22;
  fill(C_CORAL); text("X-Intercept FP = " + nf((float)fpFromOLS, 0, 3) + " kW", tx, ty); ty += 40;

  fill(C_CYAN); textSize(15); text("● Quadratic Polynomial Fit", tx, ty); ty += 24;
  fill(C_TEXT); textSize(13);
  text("TFC = " + nf((float)quadTFC[2], 0, 3) + "x² + " + nf((float)quadTFC[1], 0, 3) + "x + " + nf((float)quadTFC[0], 0, 3), tx, ty); ty += 22;
  text("R² = " + nf((float)r2QuadTFC, 0, 4) + "  |  RMSE = " + nf((float)rmseQuadTFC, 0, 4), tx, ty); ty += 40;

  fill(C_GREEN); textSize(15); text("● Manual Book Graph (Page 97)", tx, ty); ty += 24;
  fill(C_TEXT); textSize(13);
  text("Reports FP = 0.180 kW (~12% of max BP)", tx, ty); ty += 36;

  fill(0xFF1A2B46); noStroke(); rect(tx - 6, ty, 358, 134, 8);
  fill(C_AMBER); textSize(13); text("WHY DO THEY DIFFER?", tx + 6, ty + 12);
  fill(C_TEXT); textSize(12);
  text("In petrol engines, throttling & richer mixtures", tx + 6, ty + 36);
  text("make TFC vs BP curve upward (slope grows from", tx + 6, ty + 54);
  text("0.11 to 0.37 kg/kWh). Linear extrapolation yields", tx + 6, ty + 72);
  text("too-large FP, so textbooks commonly curve the", tx + 6, ty + 90);
  text("tail or apply the 10%–20% BP rule of thumb.", tx + 6, ty + 108);
}

// ============================================================================
// SCREEN 5: 3D PERFORMANCE RIBBONS & 3D BP×FP STATISTICAL SURFACE MESH
// ============================================================================
void render3DGraphsScene() {
  hint(ENABLE_DEPTH_TEST);
  perspective(PI / 3.2, (float)width / height, 10.0, 6000.0);
  camera(0, -10, 740.0 / camZoom, 0, -10, 0, 0, 1, 0);

  ambientLight(120, 130, 150);
  directionalLight(220, 235, 255, -0.3, 0.7, -0.8);

  pushMatrix();
  translate(0, 38, 0);
  rotateX(camPitch - 0.12);
  rotateY(camYaw);
  scale(uiScale * 0.92);

  // Base 3D Floor Grid
  float gw = 460, gh = 260, gd = 320;
  stroke(0xFF284268); strokeWeight(1);
  for (int i = 0; i <= 5; i++) {
    float x = map(i, 0, 5, -gw * 0.5, gw * 0.5);
    line(x, gh * 0.5, -gd * 0.5, x, gh * 0.5, gd * 0.5);
    float z = map(i, 0, 5, -gd * 0.5, gd * 0.5);
    line(-gw * 0.5, gh * 0.5, z, gw * 0.5, gh * 0.5, z);
  }
  // Vertical back plane grid
  for (int j = 0; j <= 5; j++) {
    float y = map(j, 0, 5, -gh * 0.5, gh * 0.5);
    line(-gw * 0.5, y, -gd * 0.5, gw * 0.5, y, -gd * 0.5);
  }
  // Main Coordinate Axes
  strokeWeight(2.5);
  stroke(C_CYAN);  line(-gw * 0.5, gh * 0.5, -gd * 0.5, gw * 0.5, gh * 0.5, -gd * 0.5); // BP X
  stroke(C_GREEN); line(-gw * 0.5, gh * 0.5, -gd * 0.5, -gw * 0.5, -gh * 0.5, -gd * 0.5); // Y
  stroke(C_AMBER); line(-gw * 0.5, gh * 0.5, -gd * 0.5, -gw * 0.5, gh * 0.5, gd * 0.5); // Z

  float xMax = (float)Math.max(1.70, actBP[4] * 1.12);

  if (graph3DMode == 0) {
    // --- 4 Extruded Glowing 3D Performance Curve Ribbons ---
    double fp = activeFPVal();
    float[] zPlanes = {-115, -38, 38, 115};
    int[] rCols = {C_GREEN, C_PURPLE, C_CYAN, C_CORAL};
    int segs = 40;
    for (int sIdx = 0; sIdx < 4; sIdx++) {
      float zc = zPlanes[sIdx];
      int col = rCols[sIdx];
      fill(red(col), green(col), blue(col), 175);
      stroke(col);
      strokeWeight(1.5);
      beginShape(QUAD_STRIP);
      for (int i = 0; i <= segs; i++) {
        float bx = (sIdx == 3) ? lerp(max(0.32, (float)actBP[1] * 0.72), xMax, (float)i / segs) : (xMax * i / segs);
        float yNorm = 0;
        if (sIdx == 0) yNorm = constrain((float)(bx / (bx + fp)), 0, 1);
        else if (sIdx == 1) yNorm = constrain((float)(evalPoly(quadEtaIT, bx) / 100.0), 0, 1);
        else if (sIdx == 2) yNorm = constrain((float)(evalPoly(quadEtaBT, bx) / 100.0), 0, 1);
        else yNorm = constrain((float)((ratSFC[0] + ratSFC[1] / bx) / 1.25), 0, 1);

        float vx = map(bx, 0, xMax, -gw * 0.5, gw * 0.5);
        float vy = map(yNorm, 0, 1, gh * 0.5, -gh * 0.5);
        vertex(vx, vy, zc - 10);
        vertex(vx, vy, zc + 10);
      }
      endShape();

      // Measured 3D spheres + vertical drop pins
      for (int k = 0; k < 5; k++) {
        if (sIdx == 3 && k == 0) continue;
        float bx = (float)actBP[k];
        float yVal = (sIdx == 0) ? (float)actEtaM[k] / 100.0
                   : (sIdx == 1) ? (float)actEtaIT[k] / 100.0
                   : (sIdx == 2) ? (float)actEtaBT[k] / 100.0
                   : (float)actSFC[k] / 1.25;
        float vx = map(bx, 0, xMax, -gw * 0.5, gw * 0.5);
        float vy = map(constrain(yVal, 0, 1), 0, 1, gh * 0.5, -gh * 0.5);
        stroke(red(col), green(col), blue(col), 120);
        line(vx, gh * 0.5, zc, vx, vy, zc);
        pushMatrix();
        translate(vx, vy, zc);
        noStroke();
        fill(0xFFFFFFFF);
        sphere(6);
        popMatrix();
      }
    }
  } else {
    // --- 3D Statistical Surface Mesh: BP (X) × FP (Z) → η_m or η_IT (Y) ---
    int nx = 24, nz = 18;
    float fpMin = 0.08, fpMax = 0.45;
    for (int iz = 0; iz < nz; iz++) {
      float fp0 = lerp(fpMin, fpMax, (float)iz / nz);
      float fp1 = lerp(fpMin, fpMax, (float)(iz + 1) / nz);
      float z0 = map(fp0, fpMin, fpMax, -gd * 0.5, gd * 0.5);
      float z1 = map(fp1, fpMin, fpMax, -gd * 0.5, gd * 0.5);
      beginShape(QUAD_STRIP);
      for (int ix = 0; ix <= nx; ix++) {
        float bp = xMax * ix / nx;
        float vx = map(bp, 0, xMax, -gw * 0.5, gw * 0.5);
        float eff0 = calcSurfaceVal(bp, fp0);
        float eff1 = calcSurfaceVal(bp, fp1);
        float vy0 = map(constrain(eff0 / (surfMetric == 0 ? 100.0 : 28.0), 0, 1), 0, 1, gh * 0.5, -gh * 0.5);
        float vy1 = map(constrain(eff1 / (surfMetric == 0 ? 100.0 : 28.0), 0, 1), 0, 1, gh * 0.5, -gh * 0.5);
        int c0 = lerpColor(C_BLUE, surfMetric == 0 ? C_GREEN : C_AMBER, constrain(eff0 / (surfMetric == 0 ? 95.0 : 22.0), 0, 1));
        fill(red(c0), green(c0), blue(c0), 200);
        stroke(0x44FFFFFF);
        strokeWeight(0.8);
        vertex(vx, vy0, z0);
        vertex(vx, vy1, z1);
      }
      endShape();
    }
    // Highlight current active FP slice (glowing white line if inside range)
    float fpNow = constrain((float)customFP, fpMin, fpMax);
    float zSlice = map(fpNow, fpMin, fpMax, -gd * 0.5, gd * 0.5);
    noFill(); stroke(0xFFFFFFFF); strokeWeight(4);
    beginShape();
    for (int ix = 0; ix <= nx; ix++) {
      float bp = xMax * ix / nx;
      float vx = map(bp, 0, xMax, -gw * 0.5, gw * 0.5);
      float eff = calcSurfaceVal(bp, fpNow);
      float vy = map(constrain(eff / (surfMetric == 0 ? 100.0 : 28.0), 0, 1), 0, 1, gh * 0.5, -gh * 0.5);
      vertex(vx, vy - 2, zSlice);
    }
    endShape();
  }

  popMatrix();
}

float calcSurfaceVal(float bp, float fp) {
  if (surfMetric == 0) {
    return (bp / (bp + fp)) * 100.0;
  } else {
    float tfc = max(0.35, (float)evalPoly(quadTFC, bp));
    return (float)((3600.0 * (bp + fp)) / (tfc * petrolCV) * 100.0);
  }
}

void drawScreen5_Graphs3DHUD() {
  // Top toggles
  drawBtn(26, 68, 290, 38, "3D PERFORMANCE RIBBONS", graph3DMode == 0 ? 0xFF0E7490 : C_PANEL2, C_TEXT, true);
  drawBtn(328, 68, 300, 38, "3D SURFACE (BP × FP → η)", graph3DMode == 1 ? 0xFF0E7490 : C_PANEL2, C_TEXT, true);
  if (graph3DMode == 1) {
    drawBtn(640, 68, 230, 38, surfMetric == 0 ? "Z-METRIC: η_m (%)" : "Z-METRIC: η_IT (%)", C_PANEL2, C_AMBER, true);
  }
  drawBtn(1030, 68, 224, 38, autoOrbit ? "AUTO ORBIT: ON" : "AUTO ORBIT: OFF", C_PANEL2, autoOrbit ? C_GREEN : C_MUTED, true);

  // Compact Legend
  fill(0xCC131F33); stroke(C_BORDER); strokeWeight(1.5);
  rect(26, 120, 295, graph3DMode == 0 ? 150 : 122, 10);
  textAlign(LEFT, CENTER); textSize(13);
  if (graph3DMode == 0) {
    fill(C_GREEN);  text("■ Back Z:  η_m (%) — Physical", 42, 146);
    fill(C_PURPLE); text("■ Z = -38: η_IT (%) — Quadratic", 42, 172);
    fill(C_CYAN);   text("■ Z = +38: η_BT (%) — Quadratic", 42, 198);
    fill(C_CORAL);  text("■ Front Z: SFC (scaled / 1.25)", 42, 224);
    fill(C_TEXT);   text("White spheres = Measured data", 42, 250);
  } else {
    fill(C_CYAN);   text("X-Axis: Brake Power (0 → max)", 42, 146);
    fill(C_AMBER);  text("Z-Axis: Friction Power (0.08–0.45 kW)", 42, 172);
    fill(C_GREEN);  text("Y-Axis: " + (surfMetric == 0 ? "Mech. Efficiency (0–100%)" : "Ind. Thermal Eff (0–28%)"), 42, 198);
    fill(0xFFFFFFFF); text("White curve = Active FP slice", 42, 224);
  }

  // Bottom zoom/reset controls
  drawBtn(26, HUD_H - 118, 100, 38, "ZOOM -", C_PANEL2, C_TEXT, true);
  drawBtn(136, HUD_H - 118, 100, 38, "ZOOM +", C_PANEL2, C_TEXT, true);
  drawBtn(246, HUD_H - 118, 150, 38, "RESET VIEW", C_PANEL2, C_AMBER, true);
  fill(C_MUTED); textAlign(LEFT, CENTER); textSize(13);
  text("Drag anywhere in the 3D viewport to orbit  |  Active Dataset: " + (useAuditedW ? "AUDITED W" : "BOOK W"), 416, HUD_H - 99);
}

// ============================================================================
// SCREEN 6: RESULT, PEAK METRICS & MODEL FIT SUMMARY
// ============================================================================
void drawScreen6_Summary() {
  drawCard(26, 74, 1228, 96, "OFFICIAL RESULT (PAGE 93)", C_GREEN);
  fill(C_TEXT); textAlign(LEFT, CENTER); textSize(18);
  text("Thus conducted load test on the four stroke petrol engine and various parameters of the engine are calculated.", 46, 138);

  // Peak KPI Cards
  float kw = 232, kgap = 17, kx = 26, ky = 190;
  String[] kTitles = {"PEAK BP (kW)", "PEAK IP (kW)", "MIN SFC (kg/kWh)", "PEAK η_m (%)", "PEAK η_BT / η_IT"};
  String[] kVals = {
    nf((float)actBP[4], 0, 3),
    nf((float)actIP[4], 0, 3),
    nf((float)actSFC[4], 0, 3),
    nf((float)actEtaM[4], 0, 2) + "%",
    nf((float)actEtaBT[4], 0, 1) + "% / " + nf((float)actEtaIT[4], 0, 1) + "%"
  };
  int[] kCols = {C_CYAN, C_AMBER, C_CORAL, C_GREEN, C_PURPLE};
  for (int i = 0; i < 5; i++) {
    drawCard(kx + i * (kw + kgap), ky, kw, 114, kTitles[i], kCols[i]);
    fill(0xFFFFFFFF); textAlign(CENTER, CENTER); textSize(26);
    text(kVals[i], kx + i * (kw + kgap) + kw * 0.5, ky + 72);
  }

  // Statistical Model Summary Table
  drawCard(26, 326, 610, 304, "STATISTICAL FIT SUMMARY (" + (useAuditedW ? "AUDITED W" : "BOOK W") + ")", C_CYAN);
  String[] mNames = {"TFC vs BP (Linear OLS)", "TFC vs BP (Quadratic)", "SFC vs BP (Rational a+b/x)", "η_m vs BP (Physical)", "η_BT vs BP (Quadratic)", "η_IT vs BP (Quadratic)"};
  double[] mR2   = {r2LinTFC, r2QuadTFC, r2RatSFC, r2EtaMPhys, r2EtaBT, r2EtaIT};
  double[] mRMSE = {rmseLinTFC, rmseQuadTFC, rmseRatSFC, rmseEtaMPhys, rmseEtaBT, rmseEtaIT};
  textSize(14);
  for (int i = 0; i < mNames.length; i++) {
    float ry = 378 + i * 38;
    fill(i % 2 == 0 ? 0xFF17263D : C_PANEL); noStroke(); rect(40, ry, 582, 34, 6);
    fill(C_TEXT); textAlign(LEFT, CENTER); text(mNames[i], 52, ry + 17);
    fill(mR2[i] >= 0.98 ? C_GREEN : C_AMBER);
    textAlign(RIGHT, CENTER);
    text("R² = " + nf((float)mR2[i], 0, 4) + "  |  RMSE = " + nf((float)mRMSE[i], 0, 3), 610, ry + 17);
  }

  // Key Engineering Takeaways
  drawCard(654, 326, 600, 304, "FINAL ENGINEERING CHECKLIST", C_AMBER);
  textAlign(LEFT, TOP); textSize(15);
  fill(C_TEXT);
  text("✓  All text, schematic labels, procedure (1–18), formulas (1–8),", 674, 378);
  text("    sample readings, and final tables extracted from Pages 88–98.", 674, 400);
  fill(C_CYAN);
  text("✓  Full 4-stroke P3D kinematic engine animation linked to RPM", 674, 434);
  text("    with draining burette, valves, spark flash, rope & dial gauge.", 674, 456);
  fill(C_AMBER);
  text("✓  Caught +1.00 kg borrow errors on rows 3–5, swapped w1/w2", 674, 490);
  text("    labels, CV unit typo (kJ/kg K → kJ/kg), and SFC=∞ at no load.", 674, 512);
  fill(C_GREEN);
  text("✓  Willan's line verified: OLS FP = " + nf((float)fpFromOLS, 0, 2) + " kW vs Book FP = 0.18 kW.", 674, 546);
  text("    Use top-bar toggles anytime to switch models dynamically.", 674, 568);
}

// ============================================================================
// TOUCH / POINTER INTERACTION HANDLERS (APDE FRIENDLY)
// ============================================================================
void updateVirtualMouse() {
  vmx = (mouseX - hudOx) / uiScale;
  vmy = (mouseY - hudOy) / uiScale;
}

void mousePressed() {
  updateVirtualMouse();

  // Top Bar Pills
  if (hitRect(vmx, vmy, 885, 11, 200, 34)) {
    useAuditedW = !useAuditedW;
    tableMode = useAuditedW ? 2 : 1;
    recomputeAll();
    return;
  }
  if (hitRect(vmx, vmy, 1098, 11, 160, 34)) {
    useWillanOLS = !useWillanOLS;
    recomputeAll();
    return;
  }

  // Bottom Navigation Bar
  if (hitRect(vmx, vmy, 22, HUD_H - 52, 160, 42) && curScreen > 0) {
    curScreen--;
    return;
  }
  if (hitRect(vmx, vmy, HUD_W - 182, HUD_H - 52, 160, 42)) {
    curScreen = (curScreen < TOTAL_SCREENS - 1) ? curScreen + 1 : 0;
    return;
  }
  for (int i = 0; i < TOTAL_SCREENS; i++) {
    if (dist(vmx, vmy, 430 + i * 68, HUD_H - 32) <= 24) {
      curScreen = i;
      return;
    }
  }

  // Per-Screen Buttons
  if (curScreen == 0) {
    if (hitRect(vmx, vmy, 26, 70, 260, 38)) { procPage = 0; return; }
    if (hitRect(vmx, vmy, 298, 70, 220, 38)) { procPage = 1; return; }
    if (hitRect(vmx, vmy, 530, 70, 220, 38)) { procPage = 2; return; }
  } else if (curScreen == 1) {
    for (int i = 0; i < 5; i++) {
      if (hitRect(vmx, vmy, 92 + i * 64, HUD_H - 115, 56, 34)) { selRow = i; return; }
    }
    if (hitRect(vmx, vmy, 430, HUD_H - 115, 130, 34)) { animPlaying = !animPlaying; return; }
    if (hitRect(vmx, vmy, 570, HUD_H - 115, 165, 34)) { buretteTest = !buretteTest; return; }
    if (hitRect(vmx, vmy, 746, HUD_H - 115, 145, 34)) { autoOrbit = !autoOrbit; return; }
    if (hitRect(vmx, vmy, 904, HUD_H - 115, 92, 34)) { camZoom = max(0.55, camZoom - 0.12); return; }
    if (hitRect(vmx, vmy, 1004, HUD_H - 115, 92, 34)) { camZoom = min(2.0, camZoom + 0.12); return; }
    if (hitRect(vmx, vmy, 1106, HUD_H - 115, 140, 34)) { camYaw = -0.35; camPitch = -0.25; camZoom = 1.0; return; }
    if (vmy > 60 && vmy < HUD_H - 125) dragging3D = true;
  } else if (curScreen == 2) {
    if (hitRect(vmx, vmy, 26, 68, 280, 38)) { tableMode = 0; useAuditedW = false; recomputeAll(); return; }
    if (hitRect(vmx, vmy, 316, 68, 290, 38)) { tableMode = 1; useAuditedW = false; recomputeAll(); return; }
    if (hitRect(vmx, vmy, 616, 68, 300, 38)) { tableMode = 2; useAuditedW = true; recomputeAll(); return; }
    if (hitRect(vmx, vmy, 930, 68, 324, 38)) { curScreen = 3; return; }
    for (int r = 0; r < 5; r++) {
      if (hitRect(vmx, vmy, 26, 164 + r * 52, 1138, 50)) { selRow = r; return; }
    }
  } else if (curScreen == 3) {
    for (int i = 0; i < 5; i++) {
      if (hitRect(vmx, vmy, 176 + i * 112, 68, 102, 36)) { selRow = i; return; }
    }
    if (hitRect(vmx, vmy, 766, 68, 120, 36)) { useWillanOLS = false; customFP = max(0.05, customFP - 0.02); recomputeAll(); return; }
    if (hitRect(vmx, vmy, 894, 68, 120, 36)) { useWillanOLS = false; customFP = min(1.50, customFP + 0.02); recomputeAll(); return; }
    if (hitRect(vmx, vmy, 1024, 68, 230, 36)) { useWillanOLS = false; customFP = (float)(0.15 * actBP[4]); recomputeAll(); return; }
  } else if (curScreen == 4) {
    if (hitRect(vmx, vmy, 26, 68, 300, 38)) { graph2DMode = 0; return; }
    if (hitRect(vmx, vmy, 338, 68, 300, 38)) { graph2DMode = 1; return; }
  } else if (curScreen == 5) {
    if (hitRect(vmx, vmy, 26, 68, 290, 38)) { graph3DMode = 0; return; }
    if (hitRect(vmx, vmy, 328, 68, 300, 38)) { graph3DMode = 1; return; }
    if (graph3DMode == 1 && hitRect(vmx, vmy, 640, 68, 230, 38)) { surfMetric = 1 - surfMetric; return; }
    if (hitRect(vmx, vmy, 1030, 68, 224, 38)) { autoOrbit = !autoOrbit; return; }
    if (hitRect(vmx, vmy, 26, HUD_H - 118, 100, 38)) { camZoom = max(0.55, camZoom - 0.12); return; }
    if (hitRect(vmx, vmy, 136, HUD_H - 118, 100, 38)) { camZoom = min(2.0, camZoom + 0.12); return; }
    if (hitRect(vmx, vmy, 246, HUD_H - 118, 150, 38)) { camYaw = -0.35; camPitch = -0.25; camZoom = 1.0; return; }
    if (vmy > 110 && vmy < HUD_H - 125) dragging3D = true;
  }
}

void mouseDragged() {
  if (dragging3D && (curScreen == 1 || curScreen == 5)) {
    camYaw += (mouseX - pmouseX) * 0.008;
    camPitch = constrain(camPitch + (mouseY - pmouseY) * 0.007, -1.15, 1.15);
  }
}

void mouseReleased() {
  dragging3D = false;
}
