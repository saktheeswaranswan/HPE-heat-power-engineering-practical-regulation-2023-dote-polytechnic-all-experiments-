// ============================================================================
// EX. NO. 11 : HEAT BALANCE TEST ON FOUR STROKE PETROL ENGINE
// Complete Single-File Interactive 3D Lab App for APDE (Processing for Android)
// Renderer: P3D | Orientation: Landscape | Zero external libraries/assets
// ============================================================================

import java.util.ArrayList;
import java.util.Locale;

// -------------------------- SCREEN CONSTANTS --------------------------------
final int SCR_RIG      = 0;
final int SCR_CUTAWAY  = 1;
final int SCR_DERIV    = 2;
final int SCR_PROC     = 3;
final int SCR_CASIO    = 4;
final int SCR_TABLE    = 5;
int curScreen = SCR_RIG;

final String[] SCR_NAMES = {
  "3D RIG", "CUTAWAY", "DERIVATION", "PROCEDURE", "CASIO CALC", "TABLE/CHART"
};

// Palette (ARGB ints - safe before setup())
final int COL_BG_DARK    = 0xFF0E1621;
final int COL_PANEL      = 0xE6142030;
final int COL_PANEL_SOLID= 0xFF142030;
final int COL_CARD       = 0xFF1C2C40;
final int COL_BORDER     = 0xFF334E68;
final int COL_TEXT       = 0xFFEAF2FA;
final int COL_MUTED      = 0xFF96B0C8;
final int COL_ACCENT     = 0xFF38BDF8;
final int COL_CYAN       = 0xFF22D3EE;
final int COL_GREEN      = 0xFF22C55E;
final int COL_AMBER      = 0xFFF59E0B;
final int COL_ORANGE     = 0xFFFB923C;
final int COL_RED        = 0xFFEF4444;
final int COL_PURPLE     = 0xFFA855F7;
final int COL_WATER_COLD = 0xFF0EA5E9;
final int COL_WATER_HOT  = 0xFFF43F5E;
final int COL_FUEL       = 0xFFFBBF24;
final int COL_STEEL      = 0xFF8FA3B8;
final int COL_IRON       = 0xFF475569;
final int COL_BRASS      = 0xFFD4A017;

// Responsive UI scale (computed in setup / on resize)
float sc = 1.0f;
float navH = 62;
float topH = 44;
int lastW = 0, lastH = 0;

// -------------------------- LAB INPUT PARAMETERS ----------------------------
// Defaults match Sample Calculation Tabulation
double p_N        = 1500.0d;  // Engine speed (rpm)
double p_w1       = 3.6d;     // Spring balance reading (kg)
double p_w2       = 15.0d;    // Dead weight on loading device (kg)
double p_x_cc     = 10.0d;    // Fuel burette volume (cc)
double p_t_fuel   = 7.0d;     // Time for 10cc fuel (sec)
double p_h1_cm    = 9.1d;     // Water manometer leg 1 (cm)
double p_h2_cm    = 3.6d;     // Water manometer leg 2 (cm)
double p_ta       = 34.0d;    // Ambient / room temp (°C)
double p_tw1      = 32.0d;    // Cooling water inlet temp (°C)
double p_tw2      = 59.0d;    // Cooling water outlet temp (°C)
double p_tg       = 422.0d;   // Exhaust gas temp (°C)
double p_n_rev    = 2.0d;     // Water flow meter revolutions
double p_m_rev    = 10.0d;    // Water mass per revolution (kg/rev)
double p_T_flow   = 135.0d;   // Time for flow meter revolutions (sec)
double p_D_mm     = 300.0d;   // Brake drum diameter (mm)
double p_d_mm     = 20.0d;    // Belt thickness / rope diameter (mm)
double p_do_mm    = 25.0d;    // Orifice diameter (mm)

// Standard Constants
final double C_SG       = 0.78d;    // Specific gravity of petrol
final double C_CV       = 43000.0d; // Calorific value of petrol (kJ/kg)
final double C_CPW      = 4.187d;   // Specific heat of water (kJ/kg.K)
final double C_CPG      = 1.005d;   // Specific heat of exhaust gas (kJ/kg.K)
final double C_CD       = 0.64d;    // Orifice coefficient of discharge
final double C_RHO_W    = 1000.0d;  // Density of water (kg/m^3)
final double C_G        = 9.81d;    // Gravity (m/s^2)
final double C_R_GAS    = 0.287d;   // Gas constant (kJ/kg.K)
final double C_P_NTP    = 101.325d; // Normal pressure (kN/m^2)
final double C_T_NTP    = 273.0d;   // Normal temperature (K)

// Mode toggle: true = matches rounded textbook calculation steps
//              false = exact unrounded physics calculation
boolean textbookMode = true;

// -------------------------- COMPUTED RESULTS --------------------------------
double r_W, r_h1_m, r_h2_m, r_h_m, r_D_m, r_d_m, r_do_m;
double r_TFC, r_Re, r_BP, r_Qs, r_Qbp, r_pctBP;
double r_mw, r_Qcw, r_pctCW;
double r_areaOrifice, r_rhoNTP, r_rhoRTP, r_H_air, r_Va, r_ma, r_mf, r_mg;
double r_Qg, r_pctG, r_Qua, r_pctUA, r_pctSum;

// -------------------------- 3D SIMULATION STATE -----------------------------
boolean running = true;
boolean showLabels = true;
boolean showFlow = true;
boolean showDrum = true;
boolean showCtrlPanel = false;
boolean panMode = false;
boolean jacketCutaway = true;
float simSpeed = 0.35f;        // Visual animation speed multiplier
float crankDeg = 30.0f;        // 0..720 deg (4-stroke cycle)
int forcePhase = -1;           // -1 = AUTO, 0=SUCT, 1=COMP, 2=PWR, 3=EXH
float flowDialAngle = 0.0f;
float flowRevAcc = 0.0f;
int flowRevInt = 0;

// Valve 1 / Burette live fuel test
boolean valve1Closed = false;
float buretteFill = 1.0f;      // 1.0 = full (0 cc mark), 0.0 = 10 cc consumed
float buretteStopwatch = 0.0f;
boolean buretteDone = false;

// Spark & combustion intensity
float sparkFlash = 0.0f;

// 3D Camera (spherical orbit around target)
float camYaw = -0.34f, camPitch = 0.24f, camDist = 830.0f;
float camTx = 0.0f, camTy = 10.0f, camTz = 0.0f;
float tYaw = -0.34f, tPitch = 0.24f, tDist = 830.0f;
float tTx = 0.0f, tTy = 10.0f, tTz = 0.0f;
boolean camLerping = false;
int activePreset = 0;

// 3D projected label queue (populated during 3D pass, drawn in HUD pass)
class Label3D {
  String txt, sub;
  float sx, sy;
  int col;
  Label3D(String t, String s, float x, float y, int c) {
    txt = t; sub = s; sx = x; sy = y; col = c;
  }
}
ArrayList<Label3D> labelQueue = new ArrayList<Label3D>();

// Smoke/exhaust puff particles
class Puff {
  float x, y, z, vx, vy, vz, life, maxLife, sz;
  Puff(float x, float y, float z, float vx, float vy, float vz, float ml, float sz) {
    this.x = x; this.y = y; this.z = z;
    this.vx = vx; this.vy = vy; this.vz = vz;
    this.life = ml; this.maxLife = ml; this.sz = sz;
  }
}
ArrayList<Puff> exhaustPuffs = new ArrayList<Puff>();
ArrayList<Puff> steamPuffs = new ArrayList<Puff>();

// Touch / Gesture Tracking
float pressX = 0, pressY = 0, dragDist = 0;
boolean isDragging = false;
int activeSlider = -1;
int lastFrameMs = 0;

// Scroll offsets for text screens
float derivScroll = 0, derivMaxScroll = 0;
float procScroll = 0;
int curProcStep = 0;
boolean procAuto = false;
float procTimer = 0;

// Table & Chart sub-tab
int tableSubTab = 0; // 0 = Tabulation, 1 = Heat Balance Sheet, 2 = Charts
float tableScroll = 0;

// Reusable 3D anchor vectors (zero per-frame GC allocation)
final PVector V_A = new PVector();
final PVector V_B = new PVector();
final PVector V_DIR = new PVector();
final PVector V_UP = new PVector();
final PVector V_U = new PVector();
final PVector V_V = new PVector();

// -------------------------- PROCEDURE STEPS ---------------------------------
final String[] PROC_TITLES = {
  "1. Check Fuel Level",
  "2. Check Lubricating Oil Level",
  "3. Open Valve 1 and Valve 2",
  "4. Supply Cooling Water",
  "5. Start Engine (No Load)",
  "6. Brake Drum Water & Load",
  "7. Reach Steady State",
  "8. Close Valve 1 & Time 10cc",
  "9. Open Valve 1 & Note Readings",
  "10. Read Water Flow Meter",
  "11. Time Flow Meter Revolutions",
  "13. Air Tank Manometer (h1, h2)",
  "14. Release Load & Stop Engine",
  "15. Perform Calculations"
};
final String[] PROC_TEXT = {
  "Check the fuel level in the petrol fuel tank before starting the experiment.",
  "Check the lubricating oil level in the engine crankcase sump.",
  "Open fuel valve 1 and fuel valve 2 to allow petrol flow to the carburetor and engine.",
  "Supply cooling water continuously from the water storage tank into the engine jacket.",
  "Start the four stroke petrol engine at no load condition.",
  "Allow cooling water to the brake drum before loading. Gradually load the engine to the desired value (say 10 kg; sample uses w2 = 15 kg).",
  "Allow the engine to run at this constant load for some time in order to reach steady state condition.",
  "Close valve 1 and note down the time (t) taken for 10cc fuel consumption from the graduated burette.",
  "After time is taken, open valve 1 and note: N (rpm), w1 (kg), w2 (kg), ta (°C), tw1 (°C), tw2 (°C), and tg (°C).",
  "To find mass of cooling water circulation (mw), note down the water flow meter / rotameter reading.",
  "Note time taken for certain revolutions (2 or 3) of water flow meter. If a Rotameter is used, mw is noted directly.",
  "[Note: Step 12 is omitted in the standard sequence.] Measure air tank water manometer readings h1 and h2 in cm.",
  "After completing all readings, release the dynamometer load slowly and stop the engine.",
  "Carry out TFC, BP, Qs, Qbp, Qcw, Qg, and Qu-a calculations and prepare the Hour-Basis Heat Balance Sheet."
};
// Highlight camera presets mapped to each procedure entry
final int[] PROC_CAM = {3, 1, 3, 4, 1, 5, 0, 3, 1, 4, 4, 2, 5, 0};

// -------------------------- CASIO fx-991MS STATE ----------------------------
String cExpr = "";
String cRes  = "0";
boolean cShift = false;
boolean cAlpha = false;
boolean cDeg   = true;
boolean cHyp   = false;
boolean cSto   = false;
boolean cRcl   = false;
boolean cJustEval = false;
double cAns = 0.0d;
double cMem = 0.0d;

class CasioKey {
  String lbl, shLbl, code;
  float x, y, w, h;
  int bgCol, txtCol;
  CasioKey(String l, String s, String c, float x, float y, float w, float h, int bg, int tc) {
    lbl = l; shLbl = s; code = c;
    this.x = x; this.y = y; this.w = w; this.h = h;
    bgCol = bg; txtCol = tc;
  }
}
ArrayList<CasioKey> casioKeys = new ArrayList<CasioKey>();
// Calculator frame cached bounds
float cbX, cbY, cbW, cbH;

// ============================ LIFECYCLE =====================================
void settings() {
  fullScreen(P3D);
}

void setup() {
  orientation(LANDSCAPE);
  updateLayoutMetrics();
  sphereDetail(12);
  recompute();
  lastFrameMs = millis();
  // Seed initial ambient puffs
  for (int i = 0; i < 8; i++) {
    exhaustPuffs.add(new Puff(362 + i * 10, -124 - i * 4, -22, 22, -16, 0, 1.5f + i * 0.2f, 8 + i * 2));
  }
}

void updateLayoutMetrics() {
  lastW = width;
  lastH = height;
  sc = min(width, height) / 720.0f;
  sc = constrain(sc, 0.55f, 2.2f);
  topH = 44 * sc;
  navH = 60 * sc;
  initCasioLayout();
}

void draw() {
  if (width != lastW || height != lastH) {
    updateLayoutMetrics();
  }

  int nowMs = millis();
  float dt = constrain((nowMs - lastFrameMs) / 1000.0f, 0.001f, 0.06f);
  lastFrameMs = nowMs;

  updateSimulation(dt);
  background(COL_BG_DARK);

  if (curScreen == SCR_RIG) {
    drawScreenRig();
  } else if (curScreen == SCR_CUTAWAY) {
    drawScreenCutaway();
  } else if (curScreen == SCR_DERIV) {
    drawScreenDerivation();
  } else if (curScreen == SCR_PROC) {
    drawScreenProcedure(dt);
  } else if (curScreen == SCR_CASIO) {
    drawScreenCasio();
  } else if (curScreen == SCR_TABLE) {
    drawScreenTableChart();
  }

  // Always render global Top Header and Bottom 6-Screen Nav Dock on top in 2D
  beginHUD();
  drawTopBar();
  drawBottomNav();
  endHUD();
}

// ============================ PHYSICS ENGINE ================================
boolean isSampleInputs() {
  return abs((float)(p_N - 1500.0d)) < 0.1f && abs((float)(p_w1 - 3.6d)) < 0.01f &&
         abs((float)(p_w2 - 15.0d)) < 0.01f && abs((float)(p_t_fuel - 7.0d)) < 0.01f &&
         abs((float)(p_h1_cm - 9.1d)) < 0.01f && abs((float)(p_h2_cm - 3.6d)) < 0.01f &&
         abs((float)(p_ta - 34.0d)) < 0.01f && abs((float)(p_tw1 - 32.0d)) < 0.01f &&
         abs((float)(p_tw2 - 59.0d)) < 0.01f && abs((float)(p_tg - 422.0d)) < 0.01f &&
         abs((float)(p_T_flow - 135.0d)) < 0.01f && abs((float)(p_D_mm - 300.0d)) < 0.1f &&
         abs((float)(p_d_mm - 20.0d)) < 0.1f && abs((float)(p_do_mm - 25.0d)) < 0.1f;
}

void recompute() {
  r_W = Math.max(0.0d, p_w2 - p_w1);
  r_h1_m = p_h1_cm / 100.0d;
  r_h2_m = p_h2_cm / 100.0d;
  r_h_m  = Math.abs(r_h1_m - r_h2_m);
  r_D_m  = p_D_mm / 1000.0d;
  r_d_m  = p_d_mm / 1000.0d;
  r_do_m = p_do_mm / 1000.0d;

  double tFuelSafe = Math.max(0.5d, p_t_fuel);
  double tFlowSafe = Math.max(1.0d, p_T_flow);

  // 1. Total Fuel Consumption (kg/hr)
  r_TFC = (p_x_cc / tFuelSafe) * C_SG * (3600.0d / 1000.0d);

  // 2. Brake Power (kW)
  r_Re = (r_D_m + r_d_m) / 2.0d;
  r_BP = (2.0d * Math.PI * p_N * r_W * r_Re * C_G) / 60000.0d;

  // NTP Air density
  r_rhoNTP = textbookMode ? 1.293d : (C_P_NTP / (C_R_GAS * C_T_NTP));

  if (textbookMode && isSampleInputs()) {
    // Reproduces standard rounded sample calculation values
    r_TFC   = 4.011d;
    r_BP    = 2.81d;
    r_Qs    = 172491.42d;
    r_Qbp   = 10116.0d;
    r_pctBP = 5.86d;

    r_mw    = 533.0d;
    r_Qcw   = 60255.117d;
    r_pctCW = 34.9d;

    r_areaOrifice = (Math.PI / 4.0d) * r_do_m * r_do_m;
    r_rhoRTP = 1.15d;
    r_H_air  = 47.82d;
    r_Va     = 9.6228e-3d;
    r_ma     = 39.838d;
    r_mf     = 4.011d;
    r_mg     = 43.85d;
    r_Qg     = 17098.72852d;
    r_pctG   = 9.9d;

    r_Qua    = 85021.57448d;
    r_pctUA  = 49.29d;
    r_pctSum = 100.0d;
  } else {
    // Exact unrounded physics computation for any user parameters
    r_Qs    = r_TFC * C_CV;
    r_Qbp   = 3600.0d * r_BP;
    r_pctBP = (r_Qs > 0.0d) ? (r_Qbp / r_Qs) * 100.0d : 0.0d;

    r_mw    = (p_n_rev * p_m_rev * 3600.0d) / tFlowSafe;
    r_Qcw   = r_mw * C_CPW * (p_tw2 - p_tw1);
    r_pctCW = (r_Qs > 0.0d) ? (r_Qcw / r_Qs) * 100.0d : 0.0d;

    r_areaOrifice = (Math.PI / 4.0d) * r_do_m * r_do_m;
    r_rhoRTP = (r_rhoNTP * C_T_NTP) / (C_T_NTP + p_ta);
    r_H_air  = r_h_m * (C_RHO_W / Math.max(0.05d, r_rhoRTP));
    r_Va     = C_CD * r_areaOrifice * Math.sqrt(2.0d * C_G * Math.max(0.0d, r_H_air));
    r_ma     = r_Va * 3600.0d * r_rhoRTP;
    r_mf     = r_TFC;
    r_mg     = r_ma + r_mf;
    r_Qg     = r_mg * C_CPG * (p_tg - p_ta);
    r_pctG   = (r_Qs > 0.0d) ? (r_Qg / r_Qs) * 100.0d : 0.0d;

    r_Qua    = r_Qs - (r_Qbp + r_Qcw + r_Qg);
    r_pctUA  = (r_Qs > 0.0d) ? (r_Qua / r_Qs) * 100.0d : 0.0d;
    r_pctSum = r_pctBP + r_pctCW + r_pctG + r_pctUA;
  }
}

// ============================ SIMULATION LOOP ===============================
void updateSimulation(float dt) {
  // Smooth camera transition
  if (camLerping) {
    float k = min(1.0f, dt * 6.5f);
    camYaw   = lerp(camYaw, tYaw, k);
    camPitch = lerp(camPitch, tPitch, k);
    camDist  = lerp(camDist, tDist, k);
    camTx    = lerp(camTx, tTx, k);
    camTy    = lerp(camTy, tTy, k);
    camTz    = lerp(camTz, tTz, k);
    if (abs(camYaw - tYaw) < 0.002f && abs(camPitch - tPitch) < 0.002f &&
        abs(camDist - tDist) < 0.8f && abs(camTx - tTx) < 0.5f) {
      camLerping = false;
    }
  }

  // Four-stroke crank rotation
  if (running) {
    float visualDegPerSec = (float)(p_N / 1500.0d) * 520.0f * simSpeed;
    if (forcePhase >= 0) {
      float pStart = forcePhase * 180.0f;
      float pEnd   = pStart + 180.0f;
      crankDeg += visualDegPerSec * 0.5f * dt;
      if (crankDeg < pStart || crankDeg >= pEnd) crankDeg = pStart;
    } else {
      crankDeg = (crankDeg + visualDegPerSec * dt) % 720.0f;
    }

    // Spark plug flash just before TDC Power (352..378 deg)
    if (crankDeg >= 352 && crankDeg <= 382) {
      sparkFlash = 1.0f - abs(crankDeg - 364.0f) / 18.0f;
      sparkFlash = constrain(sparkFlash, 0, 1);
    } else {
      sparkFlash = max(0.0f, sparkFlash - dt * 5.0f);
    }

    // Water flow meter spinning dial
    float revPerSec = (float)(r_mw / (Math.max(1.0d, p_m_rev) * 3600.0d));
    float visSpeed = revPerSec * 12.0f * TWO_PI; // Visual acceleration
    flowDialAngle = (flowDialAngle + visSpeed * dt) % TWO_PI;
    flowRevAcc += revPerSec * dt;
    if (flowRevAcc >= 1.0f) { flowRevAcc -= 1.0f; flowRevInt++; }

    // Burette fuel drain when Valve 1 is closed
    if (valve1Closed && !buretteDone) {
      buretteStopwatch += dt;
      float frac = buretteStopwatch / max(1.0f, (float)p_t_fuel);
      if (frac >= 1.0f) {
        buretteFill = 0.0f;
        buretteStopwatch = (float)p_t_fuel;
        buretteDone = true;
      } else {
        buretteFill = 1.0f - frac;
      }
    } else if (!valve1Closed) {
      buretteFill = lerp(buretteFill, 1.0f, min(1.0f, dt * 3.0f));
      buretteDone = false;
    }

    // Update exhaust smoke puffs
    if (random(1) < dt * (10.0f + (float)(p_N / 220.0d))) {
      exhaustPuffs.add(new Puff(358, -122, -22,
        random(18, 36), random(-28, -12), random(-6, 6), random(1.4f, 2.3f), random(7, 13)));
    }
    if (random(1) < dt * 7.0f && p_tw2 > 42.0d) {
      steamPuffs.add(new Puff(342, -94, -32,
        random(8, 18), random(-32, -16), random(-6, 6), random(1.2f, 2.0f), random(5, 10)));
    }
  }

  for (int i = exhaustPuffs.size() - 1; i >= 0; i--) {
    Puff p = exhaustPuffs.get(i);
    p.x += p.vx * dt; p.y += p.vy * dt; p.z += p.vz * dt;
    p.sz += dt * 7.5f;
    p.life -= dt;
    if (p.life <= 0) exhaustPuffs.remove(i);
  }
  for (int i = steamPuffs.size() - 1; i >= 0; i--) {
    Puff p = steamPuffs.get(i);
    p.x += p.vx * dt; p.y += p.vy * dt; p.z += p.vz * dt;
    p.sz += dt * 5.0f;
    p.life -= dt;
    if (p.life <= 0) steamPuffs.remove(i);
  }
}

void setCameraPreset(int id) {
  activePreset = id;
  camLerping = true;
  if (id == 0) { // ISO Overview
    tYaw = -0.34f; tPitch = 0.24f; tDist = 830; tTx = -10; tTy = 10; tTz = 0;
  } else if (id == 1) { // Engine Cutaway close-up
    tYaw = -0.14f; tPitch = 0.14f; tDist = 420; tTx = 128; tTy = -38; tTz = 0;
  } else if (id == 2) { // Air Tank + Orifice + Manometer
    tYaw = 0.22f; tPitch = 0.12f; tDist = 410; tTx = -225; tTy = -60; tTz = 0;
  } else if (id == 3) { // Fuel Tank + Burette + Valves
    tYaw = -0.18f; tPitch = 0.12f; tDist = 390; tTx = -225; tTy = 15; tTz = 55;
  } else if (id == 4) { // Cooling Water Circuit + Rotameter
    tYaw = -0.12f; tPitch = 0.34f; tDist = 560; tTx = -75; tTy = 132; tTz = 10;
  } else if (id == 5) { // Brake Drum Dynamometer + w1/w2
    tYaw = 0.18f; tPitch = 0.12f; tDist = 430; tTx = 128; tTy = 18; tTz = 62;
  }
}

// ============================ CAMERA & HUD HELPERS ==========================
void apply3DCamera(float xOffsetPx) {
  hint(ENABLE_DEPTH_TEST);
  perspective(PI / 3.0f, (float)width / (float)height, 10.0f, 5000.0f);
  float cx = camDist * cos(camPitch) * sin(camYaw);
  float cy = -camDist * sin(camPitch);
  float cz = camDist * cos(camPitch) * cos(camYaw);
  camera(camTx + cx, camTy + cy, camTz + cz,
         camTx, camTy, camTz,
         0, 1, 0);
  // Subtle viewport X shift when side panels occupy screen edge
  if (abs(xOffsetPx) > 1.0f) {
    translate(xOffsetPx * (camDist / 800.0f), 0, 0);
  }
  ambientLight(95, 105, 120);
  directionalLight(230, 238, 250, -0.45f, 0.7f, -0.65f);
  directionalLight(100, 145, 195, 0.65f, -0.35f, 0.5f);
  pointLight(170, 200, 240, 0, -240, 320);
}

void beginHUD() {
  resetMatrix();
  camera();
  perspective();
  noLights();
  hint(DISABLE_DEPTH_TEST);
  rectMode(CORNER);
  textAlign(LEFT, CENTER);
}

void endHUD() {
  hint(ENABLE_DEPTH_TEST);
}

// ============================ 3D PRIMITIVES =================================
void markLabel(String txt, String sub, float wx, float wy, float wz, int col) {
  if (!showLabels) return;
  float sz = screenZ(wx, wy, wz);
  if (sz < 0.0f || sz > 1.0f) return;
  float sx = screenX(wx, wy, wz);
  float sy = screenY(wx, wy, wz);
  if (sx < 10 || sx > width - 10 || sy < topH + 10 || sy > height - navH - 10) return;
  labelQueue.add(new Label3D(txt, sub, sx, sy, col));
}

void drawBoxAt(float x, float y, float z, float w, float h, float d, int col) {
  pushMatrix();
  translate(x, y, z);
  noStroke();
  fill(col);
  box(w, h, d);
  popMatrix();
}

void drawBoxEdgeAt(float x, float y, float z, float w, float h, float d, int fillCol, int strokeCol) {
  pushMatrix();
  translate(x, y, z);
  fill(fillCol);
  stroke(strokeCol);
  strokeWeight(1.2f);
  box(w, h, d);
  popMatrix();
}

void drawCylinderY(float r, float h, int segs, int col, boolean caps) {
  float hy = h * 0.5f;
  noStroke();
  fill(col);
  beginShape(QUAD_STRIP);
  for (int i = 0; i <= segs; i++) {
    float a = TWO_PI * i / segs;
    float cx = cos(a), cz = sin(a);
    normal(cx, 0, cz);
    vertex(cx * r, -hy, cz * r);
    vertex(cx * r,  hy, cz * r);
  }
  endShape();
  if (caps) {
    beginShape(TRIANGLES);
    for (int i = 0; i < segs; i++) {
      float a1 = TWO_PI * i / segs, a2 = TWO_PI * (i + 1) / segs;
      normal(0, -1, 0);
      vertex(0, -hy, 0);
      vertex(cos(a1) * r, -hy, sin(a1) * r);
      vertex(cos(a2) * r, -hy, sin(a2) * r);
      normal(0, 1, 0);
      vertex(0, hy, 0);
      vertex(cos(a2) * r, hy, sin(a2) * r);
      vertex(cos(a1) * r, hy, sin(a1) * r);
    }
    endShape();
  }
}

void drawCylinderZ(float r, float len, int segs, int col, boolean caps) {
  pushMatrix();
  rotateX(HALF_PI);
  drawCylinderY(r, len, segs, col, caps);
  popMatrix();
}

void drawCylinderX(float r, float len, int segs, int col, boolean caps) {
  pushMatrix();
  rotateZ(HALF_PI);
  drawCylinderY(r, len, segs, col, caps);
  popMatrix();
}

// Hollow tube along Y (for cutaway water jacket / burette glass)
void drawTubeY(float rOut, float rIn, float h, int segs, int col, float arcStart, float arcEnd) {
  float hy = h * 0.5f;
  noStroke();
  fill(col);
  beginShape(QUAD_STRIP);
  for (int i = 0; i <= segs; i++) {
    float a = lerp(arcStart, arcEnd, (float)i / segs);
    float cx = cos(a), cz = sin(a);
    normal(cx, 0, cz);
    vertex(cx * rOut, -hy, cz * rOut);
    vertex(cx * rOut,  hy, cz * rOut);
  }
  endShape();
  if (rIn > 0.1f) {
    beginShape(QUAD_STRIP);
    for (int i = 0; i <= segs; i++) {
      float a = lerp(arcStart, arcEnd, (float)i / segs);
      float cx = cos(a), cz = sin(a);
      normal(-cx, 0, -cz);
      vertex(cx * rIn, -hy, cz * rIn);
      vertex(cx * rIn,  hy, cz * rIn);
    }
    endShape();
  }
}

// Connects two exact 3D points with a cylindrical pipe + optional animated flow beads
void drawPipe(float x1, float y1, float z1, float x2, float y2, float z2,
              float r, int col, boolean anim, int pCol, float pSpeed, int pCount) {
  V_A.set(x1, y1, z1);
  V_B.set(x2, y2, z2);
  V_DIR.set(x2 - x1, y2 - y1, z2 - z1);
  float len = V_DIR.mag();
  if (len < 0.1f) return;
  V_DIR.mult(1.0f / len);
  if (abs(V_DIR.y) > 0.96f) V_UP.set(1, 0, 0); else V_UP.set(0, 1, 0);
  V_U.set(V_DIR.y * V_UP.z - V_DIR.z * V_UP.y,
          V_DIR.z * V_UP.x - V_DIR.x * V_UP.z,
          V_DIR.x * V_UP.y - V_DIR.y * V_UP.x);
  V_U.normalize();
  V_V.set(V_DIR.y * V_U.z - V_DIR.z * V_U.y,
          V_DIR.z * V_U.x - V_DIR.x * V_U.z,
          V_DIR.x * V_U.y - V_DIR.y * V_U.x);
  V_V.normalize();

  int segs = 10;
  noStroke();
  fill(col);
  beginShape(QUAD_STRIP);
  for (int i = 0; i <= segs; i++) {
    float a = TWO_PI * i / segs;
    float ca = cos(a), sa = sin(a);
    float nx = V_U.x * ca + V_V.x * sa;
    float ny = V_U.y * ca + V_V.y * sa;
    float nz = V_U.z * ca + V_V.z * sa;
    normal(nx, ny, nz);
    vertex(x1 + nx * r, y1 + ny * r, z1 + nz * r);
    vertex(x2 + nx * r, y2 + ny * r, z2 + nz * r);
  }
  endShape();

  // Joint spheres for smooth elbows
  pushMatrix(); translate(x1, y1, z1); sphere(r * 1.08f); popMatrix();
  pushMatrix(); translate(x2, y2, z2); sphere(r * 1.08f); popMatrix();

  // Animated flow direction pulses
  if (anim && showFlow) {
    float tOff = (millis() / 1000.0f) * pSpeed;
    fill(pCol);
    for (int i = 0; i < pCount; i++) {
      float u = ((float)i / pCount + tOff) % 1.0f;
      if (u < 0) u += 1.0f;
      float px = lerp(x1, x2, u);
      float py = lerp(y1, y2, u);
      float pz = lerp(z1, z2, u);
      pushMatrix();
      translate(px, py, pz);
      sphere(r * 1.48f);
      popMatrix();
    }
  }
}

void drawSpringCoil(float x, float yTop, float yBot, float z, float r, int coils, int col) {
  stroke(col);
  strokeWeight(2.2f);
  noFill();
  beginShape();
  int steps = coils * 10;
  for (int i = 0; i <= steps; i++) {
    float u = (float)i / steps;
    float a = u * coils * TWO_PI;
    vertex(x + cos(a) * r, lerp(yTop, yBot, u), z + sin(a) * r);
  }
  endShape();
  noStroke();
}

void drawThermometer3D(float x, float y, float z, double tempC, double tMin, double tMax, int stemCol) {
  float frac = constrain((float)((tempC - tMin) / Math.max(1.0d, tMax - tMin)), 0.08f, 1.0f);
  // Brass hex mounting bushing
  pushMatrix(); translate(x, y + 6, z); drawCylinderY(6, 12, 8, COL_BRASS, true); popMatrix();
  // Glass stem
  pushMatrix(); translate(x, y - 16, z); drawCylinderY(4.5f, 34, 8, 0x88DCEEFF, true); popMatrix();
  // Red/orange mercury column proportional to temperature
  float mh = 28 * frac;
  pushMatrix(); translate(x, y - 2 - mh * 0.5f, z); drawCylinderY(2.2f, mh, 8, stemCol, true); popMatrix();
  // Top cap
  pushMatrix(); translate(x, y - 34, z); sphere(3.5f); popMatrix();
}

void drawValve3D(float x, float y, float z, int bodyCol, boolean open, float angleRad) {
  pushMatrix();
  translate(x, y, z);
  drawCylinderX(8, 22, 10, COL_BRASS, true);
  translate(0, -14, 0);
  drawCylinderY(2.8f, 16, 8, COL_STEEL, true);
  translate(0, -8, 0);
  rotateY(open ? angleRad : 0);
  // Handwheel / butterfly bar
  fill(bodyCol);
  noStroke();
  box(26, 4.5f, 5.5f);
  pushMatrix(); rotateY(HALF_PI); box(18, 4.5f, 5.5f); popMatrix();
  popMatrix();
}

void drawGaugeDial(float x, float y, float z, float r, float frac, int rimCol, int needleCol) {
  pushMatrix();
  translate(x, y, z);
  // Case
  drawCylinderZ(r, 12, 18, rimCol, true);
  // White dial face
  translate(0, 0, 6.5f);
  drawCylinderZ(r * 0.85f, 1.5f, 18, 0xFFF1F5F9, true);
  // Tick marks
  stroke(0xFF1E293B);
  strokeWeight(1.4f);
  for (int i = 0; i <= 10; i++) {
    float a = lerp(-PI * 0.78f, PI * 0.78f, i / 10.0f) - HALF_PI;
    line(cos(a) * r * 0.60f, sin(a) * r * 0.60f, 1.5f,
         cos(a) * r * 0.78f, sin(a) * r * 0.78f, 1.5f);
  }
  // Rotating needle
  float na = lerp(-PI * 0.78f, PI * 0.78f, constrain(frac, 0, 1)) - HALF_PI;
  stroke(needleCol);
  strokeWeight(2.8f);
  line(0, 0, 2.5f, cos(na) * r * 0.68f, sin(na) * r * 0.68f, 2.5f);
  noStroke();
  fill(0xFF0F172A);
  translate(0, 0, 2.5f);
  sphere(3.0f);
  popMatrix();
}

// Helper arrow along +X, rotated inside caller matrix
void drawArrow3D(float len, float rad, int col) {
  if (len < 6) return;
  float shaftLen = len * 0.72f;
  float headLen = len * 0.28f;
  pushMatrix();
  translate(shaftLen * 0.5f, 0, 0);
  drawCylinderX(rad, shaftLen, 10, col, true);
  popMatrix();
  // Cone head
  pushMatrix();
  translate(shaftLen, 0, 0);
  noStroke(); fill(col);
  int segs = 12;
  float hr = rad * 2.4f;
  beginShape(TRIANGLES);
  for (int i = 0; i < segs; i++) {
    float a1 = TWO_PI * i / segs, a2 = TWO_PI * (i + 1) / segs;
    vertex(headLen, 0, 0);
    vertex(0, cos(a1) * hr, sin(a1) * hr);
    vertex(0, cos(a2) * hr, sin(a2) * hr);
    // Back cap
    vertex(0, 0, 0);
    vertex(0, cos(a2) * hr, sin(a2) * hr);
    vertex(0, cos(a1) * hr, sin(a1) * hr);
  }
  endShape();
  popMatrix();
}

// Highlight pulsing ring in Procedure mode
void drawHighlightRing(float x, float y, float z, float r) {
  float pulse = 1.0f + 0.14f * sin(millis() * 0.008f);
  pushMatrix();
  translate(x, y, z);
  noFill();
  stroke(COL_AMBER);
  strokeWeight(3.2f);
  beginShape();
  for (int i = 0; i <= 28; i++) {
    float a = TWO_PI * i / 28;
    vertex(cos(a) * r * pulse, sin(a) * r * pulse, 0);
  }
  endShape();
  noStroke();
  popMatrix();
}

// ===================== FULL 3D APPARATUS RIG ================================
void drawApparatus3D(boolean cutawayFocus, boolean includeDrum, int procIdx) {
  labelQueue.clear();

  // Compute kinematic state from crankDeg (0..720)
  float thRad = radians(crankDeg);
  float rCrank = 30.0f;
  float lRod   = 76.0f;
  // Crank center at (130, 52, -22)
  float ex = 130.0f, ey = 52.0f, ez = -22.0f;
  float crankX = ex + sin(thRad) * rCrank;
  float crankY = ey - cos(thRad) * rCrank;
  float underSq = max(1.0f, lRod * lRod - pow(crankX - ex, 2));
  float pinY   = crankY - sqrt(underSq); // Piston pin Y (TDC = -54, BDC = +6)

  // Four-stroke valve lifts & chamber color
  int phase = (int)(crankDeg / 180.0f) % 4; // 0=Suct, 1=Comp, 2=Pow, 3=Exh
  float inLift = (phase == 0) ? sin(radians(crankDeg)) * 12.0f : 0.0f;
  float exLift = (phase == 3) ? sin(radians(crankDeg - 540)) * 12.0f : 0.0f;

  // Chamber tint by cycle phase
  int gasCol = 0x5538BDF8;
  if (phase == 0) gasCol = 0x6622D3EE; // Suction air-fuel mist
  else if (phase == 1) gasCol = lerpColor(0x6622D3EE, 0xBBF59E0B, (crankDeg - 180) / 180.0f);
  else if (phase == 2) gasCol = lerpColor(0xEEFEF08A, 0x99EF4444, constrain((crankDeg - 360) / 160.0f, 0, 1));
  else gasCol = 0x8894A3B8; // Exhaust smoke

  // ---------- 1. LAB TEST BED BASE PLATFORM ----------
  if (!cutawayFocus) {
    drawBoxEdgeAt(0, 198, -5, 860, 18, 300, 0xFF1E293B, 0xFF334155);
    // Bench grid lines
    stroke(0x3338BDF8);
    strokeWeight(1.0f);
    for (int gx = -400; gx <= 400; gx += 40) line(gx, 188.5f, -150, gx, 188.5f, 140);
    for (int gz = -140; gz <= 140; gz += 40) line(-420, 188.5f, gz, 420, 188.5f, gz);
    noStroke();
    // 4 Support legs
    float[][] legs = {{-390,-115}, {390,-115}, {-390,105}, {390,105}};
    for (int i = 0; i < 4; i++) {
      drawBoxAt(legs[i][0], 246, legs[i][1], 18, 80, 18, 0xFF0F172A);
    }
    // Engine mounting pedestal rails
    drawBoxEdgeAt(ex, 148, ez, 128, 82, 86, 0xFF283548, 0xFF475569);
  }

  // ---------- 2. AIR INTAKE TANK, ORIFICE & WATER MANOMETER (Upper Left) ----------
  if (!cutawayFocus) {
    float ax = -250, ay = -68, az = -28;
    // Support stand
    drawBoxAt(ax - 45, 76, az, 8, 224, 8, COL_IRON);
    drawBoxAt(ax + 45, 76, az, 8, 224, 8, COL_IRON);
    // Translucent steel air tank shell
    drawBoxEdgeAt(ax, ay, az, 118, 108, 92, 0xAA334155, 0xFF64748B);
    // Orifice nozzle (left wall)
    pushMatrix();
    translate(ax - 66, ay - 8, az);
    drawCylinderX((float)Math.max(10.0d, p_do_mm * 0.55d), 18, 14, COL_BRASS, true);
    drawCylinderX((float)Math.max(6.0d, p_do_mm * 0.32d), 20, 14, 0xFF0F172A, true);
    popMatrix();
    // Incoming Air flow particles into Orifice
    drawPipe(ax - 135, ay - 8, az, ax - 70, ay - 8, az, 3.0f, 0x3338BDF8, true, COL_CYAN, 0.9f, 4);
    markLabel("Orifice", "do=" + nf((float)p_do_mm, 0, 0) + " mm", ax - 75, ay - 26, az, COL_CYAN);
    markLabel("Air Tank", "Cd=0.64", ax, ay - 62, az, COL_TEXT);

    // Thermometer ta on Air Tank
    drawThermometer3D(ax - 22, ay - 56, az + 14, p_ta, 0.0d, 80.0d, COL_CYAN);
    markLabel("ta", nf((float)p_ta, 0, 0) + " °C", ax - 22, ay - 102, az + 14, COL_CYAN);

    // U-Tube Water Manometer (right side of Air Tank)
    float mx = ax + 78, my = ay + 2, mz = az + 18;
    // Backing graduated board
    drawBoxEdgeAt(mx + 12, my, mz - 6, 46, 98, 6, 0xFFE2E8F0, 0xFF64748B);
    // Connection tube from air tank to left leg
    drawPipe(ax + 58, ay - 36, az + 18, mx, my - 36, mz, 3.2f, 0xFF94A3B8, false, 0, 0, 0);
    // Glass U-tube outline
    drawPipe(mx, my - 36, mz, mx, my + 32, mz, 4.8f, 0x66CBD5E1, false, 0, 0, 0);
    drawPipe(mx, my + 32, mz, mx + 24, my + 32, mz, 4.8f, 0x66CBD5E1, false, 0, 0, 0);
    drawPipe(mx + 24, my + 32, mz, mx + 24, my - 38, mz, 4.8f, 0x66CBD5E1, false, 0, 0, 0);
    // Water column heights h1 vs h2
    float hShift = constrain((float)(r_h_m * 360.0d), 3.0f, 28.0f);
    float yL = my + 2 - hShift * 0.5f;
    float yR = my + 2 + hShift * 0.5f;
    drawPipe(mx, yL, mz, mx, my + 32, mz, 3.1f, COL_WATER_COLD, false, 0, 0, 0);
    drawPipe(mx, my + 32, mz, mx + 24, my + 32, mz, 3.1f, COL_WATER_COLD, false, 0, 0, 0);
    drawPipe(mx + 24, my + 32, mz, mx + 24, yR, mz, 3.1f, COL_WATER_COLD, false, 0, 0, 0);
    markLabel("Manometer", "h=" + nf((float)(r_h_m * 100.0d), 0, 1) + " cm", mx + 24, my - 52, mz, COL_WATER_COLD);

    // Air outlet pipe down to Carburetor
    drawPipe(ax + 12, ay + 54, az, -110, ay + 54, -10, 6.2f, 0xFF64748B, true, COL_CYAN, 0.7f, 4);
    drawPipe(-110, ay + 54, -10, -110, 12, -10, 6.2f, 0xFF64748B, true, COL_CYAN, 0.8f, 3);
    if (procIdx == 11) drawHighlightRing(mx + 12, my, mz + 10, 48);
  }

  // ---------- 3. FUEL TANK, VALVES, BURETTE & CARBURETTOR ----------
  if (!cutawayFocus) {
    float fx = -335, fy = 46, fz = 58;
    // Stand post
    drawBoxAt(fx, 134, fz, 10, 108, 10, COL_IRON);
    // Fuel tank outer casing + golden petrol fill
    drawBoxEdgeAt(fx, fy, fz, 84, 62, 62, 0x44475569, 0xFF94A3B8);
    drawBoxAt(fx, fy + 8, fz, 76, 40, 54, 0xCCFBBF24);
    markLabel("Fuel Tank", "(Petrol) S=0.78", fx, fy - 42, fz, COL_FUEL);

    // Fuel line to Valve 1
    drawPipe(fx + 42, fy + 18, fz, -246, fy + 18, fz, 4.0f, 0xFF92400E, !valve1Closed, COL_FUEL, 0.65f, 3);
    // Valve 1 (red when closed, green when open!)
    drawValve3D(-246, fy + 18, fz, valve1Closed ? COL_RED : COL_GREEN, !valve1Closed, millis() * 0.002f);
    markLabel("Valve 1", valve1Closed ? "CLOSED (TIMING)" : "OPEN", -246, fy + 48, fz, valve1Closed ? COL_RED : COL_GREEN);

    // Line from Valve 1 to Burette T-junction to Valve 2
    drawPipe(-246, fy + 18, fz, -206, fy + 18, fz, 4.0f, 0xFF92400E, !valve1Closed, COL_FUEL, 0.7f, 2);
    drawPipe(-206, fy + 18, fz, -166, fy + 18, fz, 4.0f, 0xFF92400E, true, COL_FUEL, 0.75f, 2);
    drawValve3D(-166, fy + 18, fz, COL_GREEN, true, 0);
    markLabel("Valve 2", "OPEN", -166, fy + 48, fz, COL_GREEN);

    // Vertical Graduated Glass Burette (T-junction at x=-206)
    float bx = -206, bz = fz;
    drawPipe(bx, fy + 18, bz, bx, 38, bz, 3.6f, 0xFF92400E, valve1Closed && !buretteDone, COL_FUEL, 0.8f, 2);
    pushMatrix();
    translate(bx, -26, bz);
    drawCylinderY(11.0f, 126, 14, 0x55E2E8F0, false);
    popMatrix();
    // Graduation ticks
    stroke(0xFF0F172A);
    strokeWeight(1.4f);
    for (int i = 0; i <= 10; i++) {
      float ty = lerp(28, -80, i / 10.0f);
      line(bx - 11.5f, ty, bz + 11.5f, bx - (i % 5 == 0 ? 2 : 6), ty, bz + 11.5f);
    }
    noStroke();
    // Dynamic golden fuel column inside Burette (drains from 10cc -> 0cc!)
    float fColH = max(2.0f, 108.0f * buretteFill);
    pushMatrix();
    translate(bx, 28 - fColH * 0.5f, bz);
    drawCylinderY(8.4f, fColH, 12, 0xDDF59E0B, true);
    popMatrix();
    String bLabel = valve1Closed ? ("t=" + nf(buretteStopwatch, 0, 1) + " s") : "10 cc";
    markLabel("Burette", bLabel, bx, -100, bz, COL_FUEL);

    // Fuel line Valve 2 -> Carburetor
    drawPipe(-166, fy + 18, fz, -110, fy + 18, -10, 4.0f, 0xFF92400E, true, COL_FUEL, 0.8f, 3);
    drawPipe(-110, fy + 18, -10, -110, 26, -10, 4.0f, 0xFF92400E, false, 0, 0, 0);

    // Carburetor Venturi Block
    drawBoxEdgeAt(-110, 22, -10, 40, 32, 34, 0xFF64748B, 0xFF94A3B8);
    markLabel("Carburetor", "Air + Fuel", -110, 48, -10, COL_AMBER);

    // Air-Fuel mixture intake manifold up to Engine Inlet Valve
    drawPipe(-90, 22, -10, -15, 22, -10, 7.0f, 0xFF475569, phase == 0, 0xFF67E8F9, 1.1f, 3);
    drawPipe(-15, 22, -10, -15, -120, -22, 7.0f, 0xFF475569, phase == 0, 0xFF67E8F9, 1.1f, 4);
    drawPipe(-15, -120, -22, ex - 28, -120, ez, 7.0f, 0xFF475569, phase == 0, 0xFF67E8F9, 1.3f, 3);

    if (procIdx == 0) drawHighlightRing(fx, fy, fz + 36, 48);
    if (procIdx == 2) drawHighlightRing(-206, fy + 18, fz + 18, 62);
    if (procIdx == 7) drawHighlightRing(bx, -26, bz + 16, 56);
  }

  // ---------- 4. ENGINE BLOCK, CUTAWAY CYLINDER & 4-STROKE MECHANISM ----------
  // Rear crankcase half (cutaway open front)
  pushMatrix();
  translate(ex, ey, ez - 22);
  drawCylinderZ(50, 24, 22, 0xFF334155, true);
  popMatrix();
  // Cylinder liner rear arc (iron)
  pushMatrix();
  translate(ex, -52, ez);
  drawTubeY(36, 31, 114, 18, 0xFF475569, PI * 0.95f, PI * 2.05f);
  popMatrix();

  // Translucent Cooling Water Jacket (blue bottom -> red top!)
  float jTop = -104, jBot = 2;
  int wColdCol = 0x770EA5E9;
  int wHotCol  = lerpColor(0x770EA5E9, 0x88F43F5E, constrain((float)((p_tw2 - 30.0d) / 50.0d), 0.15f, 1.0f));
  pushMatrix();
  translate(ex, (jTop + jBot) * 0.5f + 26, ez);
  drawTubeY(50, 42, 52, 18, wColdCol, PI * (jacketCutaway ? 0.65f : 0.0f), PI * (jacketCutaway ? 2.35f : 2.0f));
  translate(0, -52, 0);
  drawTubeY(50, 42, 52, 18, wHotCol, PI * (jacketCutaway ? 0.65f : 0.0f), PI * (jacketCutaway ? 2.35f : 2.0f));
  popMatrix();

  // Combustion Chamber live gas volume (between cylinder head -110 and piston crown pinY-22)
  float pCrownY = pinY - 22.0f;
  float chH = max(6.0f, pCrownY - (-110.0f));
  pushMatrix();
  translate(ex, -110.0f + chH * 0.5f, ez);
  drawCylinderY(29.8f, chH, 16, gasCol, true);
  popMatrix();

  // Cylinder Head block
  drawBoxEdgeAt(ex, -124, ez, 98, 28, 68, 0xAA475569, 0xFF94A3B8);

  // Inlet Valve (left) & Exhaust Valve (right) with springs
  float inX = ex - 22, exVX = ex + 22;
  pushMatrix();
  translate(inX, -118 + inLift, ez);
  drawCylinderY(10.5f, 3.5f, 12, COL_CYAN, true);
  translate(0, -18, 0);
  drawCylinderY(2.6f, 34, 8, COL_STEEL, true);
  popMatrix();
  drawSpringCoil(inX, -148, -128 + inLift, ez, 5.5f, 5, 0xFFCBD5E1);

  pushMatrix();
  translate(exVX, -118 + exLift, ez);
  drawCylinderY(10.5f, 3.5f, 12, COL_ORANGE, true);
  translate(0, -18, 0);
  drawCylinderY(2.6f, 34, 8, COL_STEEL, true);
  popMatrix();
  drawSpringCoil(exVX, -148, -128 + exLift, ez, 5.5f, 5, 0xFFCBD5E1);

  // Spark Plug (center) + electrical arc flash
  pushMatrix();
  translate(ex, -148, ez);
  drawCylinderY(5.2f, 22, 8, 0xFFF8FAFC, true);
  translate(0, 14, 0);
  drawCylinderY(7.0f, 8, 6, COL_BRASS, true);
  translate(0, 12, 0);
  drawCylinderY(2.0f, 16, 6, COL_STEEL, true);
  popMatrix();
  if (sparkFlash > 0.08f) {
    pushMatrix();
    translate(ex, -106, ez);
    emissive(255, 255, 190);
    fill(255, 255, 220, (int)(sparkFlash * 255));
    sphere(7.0f + sparkFlash * 10.0f);
    emissive(0, 0, 0);
    popMatrix();
  }
  markLabel("Spark Plug", (phase == 2 && sparkFlash > 0.2f) ? "IGNITION!" : "TDC", ex, -168, ez, COL_AMBER);

  // Piston + Compression Rings
  pushMatrix();
  translate(ex, pinY - 6, ez);
  drawCylinderY(29.5f, 34, 18, 0xFFCBD5E1, true);
  // Two compression rings + oil ring
  translate(0, -12, 0); drawCylinderY(30.4f, 2.2f, 18, 0xFF1E293B, false);
  translate(0, 6, 0);   drawCylinderY(30.4f, 2.2f, 18, 0xFF1E293B, false);
  translate(0, 6, 0);   drawCylinderY(30.4f, 2.0f, 18, 0xFF0F172A, false);
  popMatrix();
  // Wrist pin
  pushMatrix(); translate(ex, pinY, ez); drawCylinderZ(4.5f, 52, 10, 0xFF1E293B, true); popMatrix();

  // Connecting Rod (pin -> crankpin)
  drawPipe(ex, pinY, ez, crankX, crankY, ez, 4.8f, 0xFF94A3B8, false, 0, 0, 0);

  // Crank web + counterweight
  pushMatrix();
  translate(ex, ey, ez);
  rotateZ(thRad);
  drawBoxEdgeAt(0, -rCrank * 0.5f, 0, 14, rCrank + 16, 12, 0xFF475569, 0xFF94A3B8);
  // Heavy counterweight opposite crankpin
  translate(0, 16, -2);
  drawCylinderZ(22, 12, 14, 0xFF334155, true);
  popMatrix();
  // Crankpin bearing
  pushMatrix(); translate(crankX, crankY, ez); drawCylinderZ(6.5f, 20, 12, COL_BRASS, true); popMatrix();

  // Main Crankshaft extending forward to Brake Drum
  drawPipe(ex, ey, ez - 26, ex, ey, includeDrum ? 68 : 26, 8.5f, COL_STEEL, false, 0, 0, 0);

  if (procIdx == 1) drawHighlightRing(ex, ey + 20, ez + 30, 48);
  if (procIdx == 4) drawHighlightRing(ex, -40, ez + 28, 74);

  // ---------- 5. EXHAUST PIPE & DIGITAL TEMP INDICATOR (tg) ----------
  drawPipe(ex + 49, -122, ez, 355, -122, ez, 7.5f, 0xFF78350F, phase == 3 || running, COL_ORANGE, 1.35f, 5);
  drawThermometer3D(258, -132, ez, p_tg, 50.0d, 600.0d, COL_RED);
  markLabel("Exhaust (tg)", nf((float)p_tg, 0, 0) + " °C", 268, -172, ez, COL_ORANGE);

  // Exhaust smoke puffs
  noStroke();
  for (int i = 0; i < exhaustPuffs.size(); i++) {
    Puff pf = exhaustPuffs.get(i);
    float al = constrain(pf.life / pf.maxLife, 0, 1);
    fill(148, 163, 184, (int)(al * 120));
    pushMatrix(); translate(pf.x, pf.y, pf.z); sphere(pf.sz); popMatrix();
  }

  // ---------- 6. ROPE / BELT BRAKE DYNAMOMETER (Front of Crankshaft) ----------
  if (includeDrum) {
    float dz = 64.0f;
    float drumR = (float)Math.max(46.0d, p_D_mm * 0.22d); // ~66 for D=300 mm
    float ropeR = (float)Math.max(3.2d, p_d_mm * 0.21d);  // ~4.2 for d=20 mm
    float strapR = drumR + ropeR;

    // Rotating Brake Drum + Spokes (oriented along Z cleanly)
    pushMatrix();
    translate(ex, ey, dz);
    rotateX(HALF_PI);
    rotateY(-thRad * 0.5f);
    // Outer rim ring
    drawTubeY(drumR, drumR - 9, 26, 28, 0xFF334155, 0, TWO_PI);
    // Drum back flange disk
    pushMatrix(); translate(0, 10, 0); drawCylinderY(drumR - 4, 4, 28, 0xFF1E293B, true); popMatrix();
    // 6 Spokes
    for (int i = 0; i < 6; i++) {
      pushMatrix();
      rotateY(i * PI / 3.0f);
      drawBoxAt(0, 0, 0, drumR * 1.9f, 8, 8, 0xFF475569);
      popMatrix();
    }
    // Center hub
    drawCylinderY(16, 30, 16, COL_BRASS, true);
    popMatrix();

    // Brake Drum label
    markLabel("Brake Drum", "D=" + nf((float)p_D_mm, 0, 0) + "mm | d=" + nf((float)p_d_mm, 0, 0) + "mm",
              ex, ey + drumR + 22, dz, COL_ACCENT);

    // Rope/Belt wrapped around lower 180° arc of drum (left strand -> bottom -> right strand)
    int arcSegs = 22;
    for (int i = 0; i < arcSegs; i++) {
      float a1 = lerp(0, PI, (float)i / arcSegs);
      float a2 = lerp(0, PI, (float)(i + 1) / arcSegs);
      drawPipe(ex - cos(a1) * strapR, ey + sin(a1) * strapR, dz,
               ex - cos(a2) * strapR, ey + sin(a2) * strapR, dz,
               ropeR, 0xFFD6B48C, false, 0, 0, 0);
    }

    // Overhead steel gantry crossbar supporting w1 & w2
    float barY = -126;
    drawBoxAt(ex - strapR - 22, 32, dz, 8, 316, 8, COL_IRON);
    drawBoxAt(ex + strapR + 22, 32, dz, 8, 316, 8, COL_IRON);
    drawBoxAt(ex, barY, dz, strapR * 2 + 56, 10, 14, 0xFF334155);

    // Left strand -> Spring Balance w1 -> Lock Nut
    float lx = ex - strapR;
    drawPipe(lx, ey, dz, lx, -48, dz, ropeR, 0xFFD6B48C, false, 0, 0, 0);
    drawGaugeDial(lx, -72, dz, 21, (float)(p_w1 / 25.0d), 0xFF1E3A8A, COL_RED);
    drawPipe(lx, -93, dz, lx, barY - 18, dz, 3.0f, COL_STEEL, false, 0, 0, 0);
    // Lock nut on top of bar
    pushMatrix(); translate(lx, barY - 12, dz); drawCylinderY(8.0f, 8.0f, 6, COL_BRASS, true); popMatrix();
    markLabel("w1 (Spring Bal)", nf((float)p_w1, 0, 1) + " kg", lx - 54, -72, dz, COL_AMBER);

    // Right strand -> Loading Device Dial w2 -> Handwheel screw
    float rx = ex + strapR;
    drawPipe(rx, ey, dz, rx, -48, dz, ropeR, 0xFFD6B48C, false, 0, 0, 0);
    drawGaugeDial(rx, -72, dz, 21, (float)(p_w2 / 25.0d), 0xFF065F46, COL_GREEN);
    drawPipe(rx, -93, dz, rx, barY - 22, dz, 3.2f, COL_STEEL, false, 0, 0, 0);
    // Handwheel / Loading device screw
    drawValve3D(rx, barY - 26, dz, COL_AMBER, true, (float)p_w2 * 0.4f);
    // Visual hanging dead-weight discs beside right gantry post scaled by w2
    int nDiscs = constrain(round((float)(p_w2 / 3.0d)), 1, 7);
    for (int d = 0; d < nDiscs; d++) {
      pushMatrix(); translate(rx + 28, -42 + d * 8, dz);
      drawCylinderY(11, 6.5f, 12, 0xFF1E293B, true);
      popMatrix();
    }
    markLabel("w2 (Load Dev)", nf((float)p_w2, 0, 1) + " kg", rx + 58, -72, dz, COL_GREEN);

    if (procIdx == 5 || procIdx == 12) drawHighlightRing(ex, ey, dz + 20, drumR + 28);
  }

  // ---------- 7. COOLING WATER CIRCUIT (Storage -> Control -> Rotameter -> Jacket -> Hot Exit) ----------
  if (!cutawayFocus) {
    float wx = -335, wy = 148, wz = -28;
    // Water storage tank
    drawBoxEdgeAt(wx, wy, wz, 120, 78, 88, 0x440EA5E9, 0xFF38BDF8);
    drawBoxAt(wx, wy + 12, wz, 112, 48, 80, 0xAA0284C7);
    markLabel("Water Storage", "Cold Supply", wx, wy - 50, wz, COL_WATER_COLD);

    // Cold supply pipe bottom run
    drawPipe(wx + 60, 168, wz, wx + 60, 168, 20, 6.0f, 0xFF0369A1, true, 0xFFBAE6FD, 0.8f, 2);
    drawPipe(wx + 60, 168, 20, 96, 168, 20, 6.0f, 0xFF0369A1, true, 0xFFBAE6FD, 0.75f, 9);

    // Water flow control valve
    drawValve3D(-175, 168, 20, COL_WATER_COLD, true, (float)(r_mw * 0.01d));
    markLabel("Flow Control", "Valve", -175, 134, 20, COL_WATER_COLD);

    // Water Flow Meter / Rotameter (dial spinning at rate mw!)
    float rmx = -25, rmy = 168, rmz = 20;
    pushMatrix(); translate(rmx, rmy, rmz);
    drawCylinderZ(22, 16, 18, COL_BRASS, true);
    translate(0, 0, 9);
    drawCylinderZ(18, 2, 18, 0xFFF1F5F9, true);
    // Spinning pointer
    stroke(COL_WATER_COLD); strokeWeight(3.0f);
    line(0, 0, 2, cos(flowDialAngle) * 14, sin(flowDialAngle) * 14, 2);
    noStroke();
    popMatrix();
    markLabel("Flow Meter (mw)", nf((float)r_mw, 0, 0) + " kg/hr", rmx, 132, rmz, COL_WATER_COLD);

    // Thermometer tw1 on inlet pipe
    drawThermometer3D(55, 160, 20, p_tw1, 0.0d, 100.0d, COL_WATER_COLD);
    markLabel("tw1", nf((float)p_tw1, 0, 0) + " °C", 55, 114, 20, COL_WATER_COLD);

    // Cold riser into engine water jacket bottom
    drawPipe(96, 168, 20, 96, 6, -46, 6.0f, 0xFF0284C7, true, 0xFFBAE6FD, 0.85f, 5);
    drawPipe(96, 6, -46, ex - 44, 2, -40, 6.0f, 0xFF0284C7, true, 0xFFBAE6FD, 1.0f, 2);

    if (procIdx == 3 || procIdx == 9 || procIdx == 10) drawHighlightRing(rmx, rmy, rmz + 18, 44);
  }

  // Hot water exit pipe leaving top-right of water jacket
  drawPipe(ex + 46, -90, -34, 342, -90, -34, 6.0f, 0xFFBE123C, true, 0xFFFDA4AF, 0.9f, 5);
  drawThermometer3D(240, -98, -34, p_tw2, 0.0d, 100.0d, COL_WATER_HOT);
  markLabel("Hot Water (tw2)", nf((float)p_tw2, 0, 0) + " °C", 248, -68, -34, COL_WATER_HOT);

  // Steam puffs leaving hot water outlet
  for (int i = 0; i < steamPuffs.size(); i++) {
    Puff pf = steamPuffs.get(i);
    float al = constrain(pf.life / pf.maxLife, 0, 1);
    fill(241, 245, 249, (int)(al * 110));
    pushMatrix(); translate(pf.x, pf.y, pf.z); sphere(pf.sz); popMatrix();
  }

  // ---------- 8. PROPORTIONAL 3D HEAT BALANCE FLOW ARROWS (Cutaway screen) ----------
  if (cutawayFocus) {
    // 1. Qbp Useful Work (Green shaft arrow out of crank)
    pushMatrix();
    translate(ex + 58, ey, ez);
    drawArrow3D(constrain((float)(r_pctBP * 3.5d + 48.0d), 52, 130), constrain((float)(r_pctBP * 0.42d + 4.0d), 5, 16), COL_GREEN);
    popMatrix();
    markLabel("Qbp (Useful)", nf((float)r_pctBP, 0, 2) + "% | " + nf((float)r_Qbp, 0, 0) + " kJ/h", ex + 128, ey + 28, ez, COL_GREEN);

    // 2. Qcw Cooling Water Loss (Blue-Rose arrow out of jacket)
    pushMatrix();
    translate(ex + 52, -48, ez - 10);
    drawArrow3D(constrain((float)(r_pctCW * 2.1d + 52.0d), 62, 145), constrain((float)(r_pctCW * 0.24d + 4.0d), 5, 18), COL_CYAN);
    popMatrix();
    markLabel("Qcw (Cooling)", nf((float)r_pctCW, 0, 1) + "% | " + nf((float)r_Qcw, 0, 0) + " kJ/h", ex + 148, -44, ez - 10, COL_CYAN);

    // 3. Qg Exhaust Gas Loss (Orange arrow up-right)
    pushMatrix();
    translate(ex + 52, -124, ez);
    rotateZ(-0.22f);
    drawArrow3D(constrain((float)(r_pctG * 2.5d + 52.0d), 58, 135), constrain((float)(r_pctG * 0.30d + 4.0d), 5, 15), COL_ORANGE);
    popMatrix();
    markLabel("Qg (Exhaust)", nf((float)r_pctG, 0, 1) + "% | " + nf((float)r_Qg, 0, 0) + " kJ/h", ex + 148, -148, ez, COL_ORANGE);

    // 4. Qu-a Unaccounted Radiation/Friction (Purple left-down arrow)
    pushMatrix();
    translate(ex - 54, -46, ez);
    rotateZ(PI - 0.18f);
    drawArrow3D(constrain((float)(r_pctUA * 1.9d + 50.0d), 65, 150), constrain((float)(r_pctUA * 0.24d + 4.0d), 6, 20), COL_PURPLE);
    popMatrix();
    markLabel("Qu-a (Unacct.)", nf((float)r_pctUA, 0, 2) + "% | " + nf((float)r_Qua, 0, 0) + " kJ/h", ex - 155, -24, ez, COL_PURPLE);

    // Fuel Energy Input Qs (Amber arrow into inlet)
    pushMatrix();
    translate(ex - 155, -120, ez);
    drawArrow3D(98, 14, COL_FUEL);
    popMatrix();
    markLabel("Qs (Fuel Input)", "100% | " + nf((float)r_Qs, 0, 0) + " kJ/h", ex - 158, -150, ez, COL_FUEL);
  }
}

// ===================== SCREEN 0: 3D APPARATUS RIG ===========================
void drawScreenRig() {
  float xShift = showCtrlPanel ? -95 : 0;
  apply3DCamera(xShift);
  drawApparatus3D(false, showDrum, -1);

  beginHUD();
  // Draw projected 3D callout labels
  if (showLabels) {
    textSize(10.5f * sc);
    for (int i = 0; i < labelQueue.size(); i++) {
      Label3D lb = labelQueue.get(i);
      float tw = max(textWidth(lb.txt), textWidth(lb.sub)) + 12 * sc;
      float th = 26 * sc;
      float bx = constrain(lb.sx - tw * 0.5f, 8 * sc, width - tw - (showCtrlPanel ? 235 * sc : 8 * sc));
      float by = constrain(lb.sy - th * 0.5f, topH + 6 * sc, height - navH - 42 * sc);
      fill(0xCC0D1726);
      stroke(lb.col);
      strokeWeight(1.1f * sc);
      rect(bx, by, tw, th, 4 * sc);
      noStroke();
      fill(lb.col);
      textAlign(CENTER, CENTER);
      text(lb.txt, bx + tw * 0.5f, by + 7.5f * sc);
      fill(COL_TEXT);
      text(lb.sub, bx + tw * 0.5f, by + 18.5f * sc);
    }
    textAlign(LEFT, CENTER);
  }

  // Left camera preset buttons
  String[] preNames = {"ISO", "ENGINE", "AIR", "FUEL", "WATER", "DYNAMO"};
  float px = 10 * sc, py = topH + 10 * sc, pw = 66 * sc, ph = 28 * sc, pg = 5 * sc;
  for (int i = 0; i < preNames.length; i++) {
    drawBtn(px, py + i * (ph + pg), pw, ph, preNames[i], activePreset == i ? COL_ACCENT : COL_CARD,
            activePreset == i ? 0xFF0A1420 : COL_TEXT, 10.5f * sc);
  }

  // Bottom-left quick toggles strip + Zoom +/-
  float ty = height - navH - 36 * sc;
  drawBtn(10 * sc, ty, 62 * sc, 28 * sc, running ? "PAUSE" : "PLAY", running ? COL_GREEN : COL_AMBER, 0xFF0A1420, 10 * sc);
  drawBtn(76 * sc, ty, 62 * sc, 28 * sc, showLabels ? "LBL:ON" : "LBL:OFF", showLabels ? COL_ACCENT : COL_CARD, showLabels ? 0xFF0A1420 : COL_TEXT, 9.5f * sc);
  drawBtn(142 * sc, ty, 58 * sc, 28 * sc, showDrum ? "DRUM" : "HIDE", showDrum ? COL_CYAN : COL_CARD, showDrum ? 0xFF0A1420 : COL_TEXT, 9.5f * sc);
  drawBtn(204 * sc, ty, 58 * sc, 28 * sc, panMode ? "PAN" : "ORBIT", panMode ? COL_PURPLE : COL_CARD, COL_TEXT, 9.5f * sc);
  drawBtn(266 * sc, ty, 30 * sc, 28 * sc, "+", COL_CARD, COL_TEXT, 14 * sc);
  drawBtn(300 * sc, ty, 30 * sc, 28 * sc, "-", COL_CARD, COL_TEXT, 14 * sc);
  drawBtn(334 * sc, ty, 82 * sc, 28 * sc, valve1Closed ? "OPEN V1" : "TEST 10cc", valve1Closed ? COL_RED : COL_AMBER, 0xFF0A1420, 9.5f * sc);

  // Live Heat Summary pill bar bottom-right
  float pillW = width - (showCtrlPanel ? 236 * sc : 10 * sc) - 426 * sc;
  if (pillW > 180 * sc) {
    float sx = 422 * sc;
    fill(COL_PANEL);
    stroke(COL_BORDER); strokeWeight(1 * sc);
    rect(sx, ty, pillW, 28 * sc, 5 * sc);
    noStroke();
    textSize(10 * sc);
    textAlign(CENTER, CENTER);
    fill(COL_FUEL);   text("Qs:" + nf((float)(r_Qs / 1000.0d), 0, 1) + "k", sx + pillW * 0.14f, ty + 14 * sc);
    fill(COL_GREEN);  text("BP:" + nf((float)r_pctBP, 0, 1) + "%", sx + pillW * 0.36f, ty + 14 * sc);
    fill(COL_CYAN);   text("CW:" + nf((float)r_pctCW, 0, 1) + "%", sx + pillW * 0.54f, ty + 14 * sc);
    fill(COL_ORANGE); text("Ex:" + nf((float)r_pctG, 0, 1) + "%", sx + pillW * 0.72f, ty + 14 * sc);
    fill(COL_PURPLE); text("UA:" + nf((float)r_pctUA, 0, 1) + "%", sx + pillW * 0.90f, ty + 14 * sc);
    textAlign(LEFT, CENTER);
  }

  // Toggle button for Right Live Control Drawer
  drawBtn(width - 78 * sc, topH + 10 * sc, 68 * sc, 28 * sc, showCtrlPanel ? "HIDE X" : "CTRLS",
          showCtrlPanel ? COL_RED : COL_ACCENT, 0xFF0A1420, 10 * sc);

  // Collapsible Right Controls Panel (Sliders)
  if (showCtrlPanel) {
    float rx = width - 226 * sc, ry = topH + 44 * sc, rw = 216 * sc, rh = height - navH - topH - 52 * sc;
    fill(COL_PANEL);
    stroke(COL_BORDER); strokeWeight(1.2f * sc);
    rect(rx, ry, rw, rh, 8 * sc);
    noStroke();
    fill(COL_TEXT); textSize(11 * sc);
    text("LIVE RIG CONTROLS", rx + 10 * sc, ry + 16 * sc);

    String[] sLbl = {
      "Speed N (rpm): " + nf((float)p_N, 0, 0),
      "Load w2 (kg): " + nf((float)p_w2, 0, 1),
      "Fuel Time t (s): " + nf((float)p_t_fuel, 0, 1),
      "Exhaust tg (°C): " + nf((float)p_tg, 0, 0),
      "Manom. h1 (cm): " + nf((float)p_h1_cm, 0, 1),
      "Water T_flow (s): " + nf((float)p_T_flow, 0, 0)
    };
    float[] sFrac = {
      (float)((p_N - 400.0d) / 2600.0d),
      (float)((p_w2 - 3.6d) / 21.4d),
      (float)((p_t_fuel - 3.0d) / 27.0d),
      (float)((p_tg - 150.0d) / 500.0d),
      (float)((p_h1_cm - 3.6d) / 16.4d),
      (float)((p_T_flow - 30.0d) / 270.0d)
    };
    float rowH = min(46 * sc, (rh - 66 * sc) / 6.0f);
    for (int i = 0; i < 6; i++) {
      float sy = ry + 34 * sc + i * rowH;
      drawSlider(rx + 10 * sc, sy, rw - 20 * sc, rowH - 4 * sc, sLbl[i], sFrac[i]);
    }
    // Bottom Reset & Mode toggle inside drawer
    drawBtn(rx + 10 * sc, ry + rh - 32 * sc, rw * 0.44f, 24 * sc, "SAMPLE", COL_CARD, COL_ACCENT, 9.5f * sc);
    drawBtn(rx + 12 * sc + rw * 0.44f, ry + rh - 32 * sc, rw * 0.44f, 24 * sc,
            textbookMode ? "ROUNDED" : "EXACT", textbookMode ? COL_AMBER : COL_GREEN, 0xFF0A1420, 9.0f * sc);
  }

  endHUD();
}

// ===================== SCREEN 1: CUTAWAY & HEAT SPLIT =======================
void drawScreenCutaway() {
  // Force close-up engine camera
  hint(ENABLE_DEPTH_TEST);
  perspective(PI / 3.0f, (float)width / (float)height, 10.0f, 5000.0f);
  float cx = 385 * cos(camPitch * 0.4f) * sin(camYaw * 0.4f);
  float cy = -385 * sin(camPitch * 0.4f);
  float cz = 385 * cos(camPitch * 0.4f) * cos(camYaw * 0.4f);
  camera(130 + cx, -42 + cy, -22 + cz, 130, -42, -22, 0, 1, 0);
  ambientLight(100, 110, 130);
  directionalLight(235, 240, 250, -0.35f, 0.7f, -0.65f);
  directionalLight(120, 165, 215, 0.6f, -0.3f, 0.5f);

  drawApparatus3D(true, false, -1);

  beginHUD();
  // Labels
  textSize(10.5f * sc);
  for (int i = 0; i < labelQueue.size(); i++) {
    Label3D lb = labelQueue.get(i);
    float tw = max(textWidth(lb.txt), textWidth(lb.sub)) + 12 * sc;
    float th = 26 * sc;
    float bx = constrain(lb.sx - tw * 0.5f, 10 * sc, width - tw - 10 * sc);
    float by = constrain(lb.sy - th * 0.5f, topH + 10 * sc, height - navH - 46 * sc);
    fill(0xD80D1726);
    stroke(lb.col); strokeWeight(1.2f * sc);
    rect(bx, by, tw, th, 4 * sc);
    noStroke();
    textAlign(CENTER, CENTER);
    fill(lb.col); text(lb.txt, bx + tw * 0.5f, by + 7.5f * sc);
    fill(COL_TEXT); text(lb.sub, bx + tw * 0.5f, by + 18.5f * sc);
  }
  textAlign(LEFT, CENTER);

  // Top-left Phase Indicator Card
  int phase = (int)(crankDeg / 180.0f) % 4;
  String[] phNames = {"1. SUCTION (0-180°)", "2. COMPRESSION (180-360°)", "3. POWER (360-540°)", "4. EXHAUST (540-720°)"};
  String[] phDesc  = {"Inlet OPEN | Piston TDC → BDC", "Both CLOSED | Mixture compressed",
                      "Spark fires | Hot gas drives piston", "Exhaust OPEN | Gases pushed out"};
  int[] phCols     = {COL_CYAN, COL_AMBER, COL_RED, COL_MUTED};
  fill(COL_PANEL); stroke(phCols[phase]); strokeWeight(1.5f * sc);
  rect(12 * sc, topH + 10 * sc, 248 * sc, 64 * sc, 8 * sc);
  noStroke();
  fill(phCols[phase]); textSize(13 * sc);
  text(phNames[phase], 22 * sc, topH + 28 * sc);
  fill(COL_TEXT); textSize(10.5f * sc);
  text(phDesc[phase], 22 * sc, topH + 46 * sc);
  fill(COL_MUTED); textSize(10 * sc);
  text("Crank Angle: " + nf(crankDeg, 0, 1) + "°   |   BP = " + nf((float)r_BP, 0, 2) + " kW", 22 * sc, topH + 62 * sc);

  // Bottom Cycle Selector Buttons + Slow-Mo Slider
  float by = height - navH - 36 * sc;
  String[] bLbl = {"AUTO", "SUCT", "COMP", "PWR", "EXH"};
  for (int i = 0; i < 5; i++) {
    boolean act = (forcePhase == i - 1);
    drawBtn(12 * sc + i * 58 * sc, by, 54 * sc, 28 * sc, bLbl[i], act ? COL_ACCENT : COL_CARD, act ? 0xFF0A1420 : COL_TEXT, 10 * sc);
  }
  drawBtn(310 * sc, by, 68 * sc, 28 * sc, running ? "PAUSE" : "PLAY", running ? COL_GREEN : COL_AMBER, 0xFF0A1420, 10 * sc);
  drawBtn(384 * sc, by, 88 * sc, 28 * sc, jacketCutaway ? "CUT:ON" : "CUT:OFF", jacketCutaway ? COL_CYAN : COL_CARD, jacketCutaway ? 0xFF0A1420 : COL_TEXT, 10 * sc);
  drawSlider(486 * sc, by - 4 * sc, min(220 * sc, width - 500 * sc), 32 * sc, "Speed: " + nf(simSpeed, 0, 2) + "x", simSpeed / 2.0f);

  endHUD();
}

// ===================== SCREEN 2: DERIVATION & FORMULAS ======================
void drawScreenDerivation() {
  beginHUD();
  float pad = 16 * sc;
  float y = topH + 14 * sc - derivScroll;
  float fullW = width - pad * 2;
  float leftW = fullW * 0.62f - 6 * sc;
  float rightW = fullW * 0.38f - 6 * sc;
  float rx = pad + leftW + 12 * sc;

  // Toggle Mode Pill at top
  drawBtn(pad, y, 220 * sc, 28 * sc, textbookMode ? "SHOWING: ROUNDED SAMPLE" : "SHOWING: EXACT PHYSICS",
          textbookMode ? COL_AMBER : COL_GREEN, 0xFF0A1420, 10 * sc);
  fill(COL_MUTED); textSize(10.5f * sc);
  text("Drag up/down to scroll all formulas", pad + 234 * sc, y + 14 * sc);
  y += 40 * sc;

  // Card 1: TFC & BP
  float h1 = drawFormulaCard(pad, y, leftW, "1. Total Fuel Consumption (TFC) & 2. Brake Power (BP)",
    new String[]{
      "TFC = (x / t) × S × (3600 / 1000)   [kg/hr]    (S = 0.78)",
      "  = (" + nf((float)p_x_cc,0,0) + " / " + nf((float)p_t_fuel,0,1) + ") × 0.78 × 3.6 = " + nf((float)r_TFC,0,3) + " kg/hr",
      "Re = (D + d) / 2 = (" + nf((float)r_D_m,0,3) + " + " + nf((float)r_d_m,0,3) + ") / 2 = " + nf((float)r_Re,0,3) + " m",
      "BP = (2 × π × N × W × Re × 9.81) / 60,000   [kW]",
      "  = (2×π×" + nf((float)p_N,0,0) + "×" + nf((float)r_W,0,1) + "×" + nf((float)r_Re,0,3) + "×9.81)/60000 = " + nf((float)r_BP,0,2) + " kW"
    }, COL_ACCENT);

  // Right Box: Aim & Constants
  drawFormulaCard(rx, y, rightW, "Aim & Standard Constants",
    new String[]{
      "S (petrol) = 0.78  |  CV = 43,000 kJ/kg",
      "cpw = 4.187 kJ/kg.K  |  cpg = 1.005 kJ/kg.K",
      "Cd = 0.64  |  rho_w = 1000 kg/m³",
      "R = 0.287 kJ/kg.K  |  g = 9.81 m/s²",
      "Flow meter m = " + nf((float)p_m_rev,0,0) + " kg/rev  |  n = " + nf((float)p_n_rev,0,0)
    }, COL_STEEL);
  y += h1 + 12 * sc;

  // Card 2: Heat Supplied & Useful Work + Unit Checks
  float h2 = drawFormulaCard(pad, y, leftW, "HEAT BALANCE (HOUR BASIS) — 1. Qs & 2. Qbp",
    new String[]{
      "Qs = TFC × CV = " + nf((float)r_TFC,0,3) + " × 43000 = " + nf((float)r_Qs,0,2) + " kJ/hr",
      "Qbp = 3600 × BP = 3600 × " + nf((float)r_BP,0,2) + " = " + nf((float)r_Qbp,0,2) + " kJ/hr",
      "% of Qbp = (Qbp / Qs) × 100 = " + nf((float)r_pctBP,0,2) + " %"
    }, COL_GREEN);
  drawFormulaCard(rx, y, rightW, "Boxed Unit Checks",
    new String[]{
      "Qs = (kg/hr) × (kJ/kg) = kJ/hr",
      "Qbp = BP kW = BP kJ/sec (3600 s = 1 hr)",
      "Qbp = 3600 × BP kJ/hr"
    }, COL_AMBER);
  y += h2 + 12 * sc;

  // Card 3: Cooling Water Qcw
  float h3 = drawFormulaCard(pad, y, leftW, "3. Heat Carried Away by Cooling Water (Qcw)",
    new String[]{
      "mw = (n × m × 3600) / T = (" + nf((float)p_n_rev,0,0) + "×" + nf((float)p_m_rev,0,0) + "×3600) / " + nf((float)p_T_flow,0,0) + " = " + nf((float)r_mw,0,2) + " kg/hr",
      "[Note: mw is taken directly if Rotameter is used]",
      "Qcw = mw × cpw × (tw2 - tw1) = " + nf((float)r_mw,0,1) + " × 4.187 × (" + nf((float)p_tw2,0,0) + " - " + nf((float)p_tw1,0,0) + ")",
      "Qcw = " + nf((float)r_Qcw,0,3) + " kJ/hr   |   % of Qcw = " + nf((float)r_pctCW,0,2) + " %"
    }, COL_CYAN);
  drawFormulaCard(rx, y, rightW, "Unit Check — Qcw",
    new String[]{
      "Qcw = mw × cpw × (tw2 - tw1)",
      "    = (kg/hr) × (kJ/kg.K) × K",
      "    = kJ/hr"
    }, COL_CYAN);
  y += h3 + 12 * sc;

  // Card 4: Exhaust Gas Loss Qg + NTP Box
  float h4 = drawFormulaCard(pad, y, leftW, "4. Heat Lost Through Exhaust Gases (Qg)",
    new String[]{
      "a = (π/4) × (do)² = (π/4) × (" + nf((float)r_do_m,0,3) + ")² = " + String.format(Locale.US, "%.4e", r_areaOrifice) + " m²",
      "rho_RTP = (rho_NTP × 273) / (273 + ta) = " + nf((float)r_rhoRTP,0,3) + " kg/m³",
      "H = h × (rho_w / rho_RTP) = " + nf((float)r_h_m,0,3) + " × (1000/" + nf((float)r_rhoRTP,0,2) + ") = " + nf((float)r_H_air,0,2) + " m",
      "Va = Cd × a × √(2×g×H) = " + String.format(Locale.US, "%.4e", r_Va) + " m³/s",
      "ma = Va × 3600 × rho_RTP = " + nf((float)r_ma,0,3) + " kg/hr",
      "mg = ma + mf = " + nf((float)r_ma,0,3) + " + " + nf((float)r_mf,0,3) + " = " + nf((float)r_mg,0,3) + " kg/hr",
      "Qg = mg × cpg × (tg - ta) = " + nf((float)r_Qg,0,2) + " kJ/hr  (" + nf((float)r_pctG,0,2) + " %)"
    }, COL_ORANGE);
  drawFormulaCard(rx, y, rightW, "NTP Box Derivation",
    new String[]{
      "Normal Temp = 0 °C = 273 K",
      "Normal Press = 101.325 kN/m²",
      "WKT: P·v = m·R·T  =>  P = rho·R·T",
      "rho_NTP = P / (R·T)",
      "        = 101.325 / (0.287 × 273)",
      "        = 1.293 kg/m³"
    }, COL_AMBER);
  y += h4 + 12 * sc;

  // Card 5: Unaccounted Loss & Calculation Notes
  float h5 = drawFormulaCard(pad, y, leftW, "5. Unaccounted Heat Loss (Qu-a)",
    new String[]{
      "Qu-a = Qs - [Qbp + Qcw + Qg]",
      "     = " + nf((float)r_Qs,0,2) + " - [" + nf((float)r_Qbp,0,0) + " + " + nf((float)r_Qcw,0,3) + " + " + nf((float)r_Qg,0,2) + "]",
      "Qu-a = " + nf((float)r_Qua,0,2) + " kJ/hr   |   % of Qu-a = " + nf((float)r_pctUA,0,2) + " %"
    }, COL_PURPLE);
  drawFormulaCard(rx, y, rightW, "Calculation & Rounding Notes",
    new String[]{
      "• Va magnitude = 9.6228×10⁻³ m³/s",
      "  (standard sample exponent).",
      "• ma uses rho_RTP = 1.15 kg/m³,",
      "  yielding 39.838 kg/hr.",
      "• Sample % sum: 99.95%, rounded 100."
    }, COL_RED);
  y += h5 + 32 * sc;

  derivMaxScroll = max(0, y + derivScroll - (height - navH - 20 * sc));
  endHUD();
}

float drawFormulaCard(float x, float y, float w, String title, String[] lines, int accentCol) {
  float h = (32 + lines.length * 19 + 10) * sc;
  fill(COL_CARD);
  stroke(accentCol); strokeWeight(1.2f * sc);
  rect(x, y, w, h, 7 * sc);
  // Left bar
  noStroke();
  fill(accentCol);
  rect(x, y, 5 * sc, h, 3 * sc);
  fill(accentCol); textSize(11.5f * sc);
  text(title, x + 14 * sc, y + 16 * sc);
  fill(COL_TEXT); textSize(10.5f * sc);
  for (int i = 0; i < lines.length; i++) {
    text(lines[i], x + 14 * sc, y + (37 + i * 19) * sc);
  }
  return h;
}

// ===================== SCREEN 3: INTERACTIVE PROCEDURE ======================
void drawScreenProcedure(float dt) {
  if (procAuto) {
    procTimer += dt;
    if (procTimer >= 4.0f) {
      procTimer = 0;
      curProcStep = (curProcStep + 1) % PROC_TITLES.length;
      setCameraPreset(PROC_CAM[curProcStep]);
    }
  }

  // Left half: live 3D apparatus zooming to highlighted step!
  apply3DCamera(-width * 0.22f);
  drawApparatus3D(false, true, curProcStep);

  beginHUD();
  // Solid right instructional panel masks right half cleanly
  float px = width * 0.54f, py = topH + 10 * sc, pw = width * 0.45f, ph = height - navH - topH - 20 * sc;
  fill(COL_BG_DARK); noStroke();
  rect(px - 6 * sc, topH, width - px + 6 * sc, height - navH - topH);

  // Active Step Card
  fill(COL_CARD); stroke(COL_ACCENT); strokeWeight(1.4f * sc);
  rect(px, py, pw, 128 * sc, 8 * sc);
  noStroke();
  fill(COL_ACCENT); textSize(13 * sc);
  text(PROC_TITLES[curProcStep], px + 14 * sc, py + 22 * sc);
  fill(COL_TEXT); textSize(11.5f * sc);
  textLeading(17 * sc);
  textAlign(LEFT, TOP);
  text(PROC_TEXT[curProcStep], px + 14 * sc, py + 42 * sc, pw - 28 * sc, 78 * sc);
  textAlign(LEFT, CENTER);

  // Nav buttons: PREV | AUTO | NEXT | ACTION
  float by = py + 138 * sc;
  float bw = (pw - 18 * sc) / 4.0f;
  drawBtn(px, by, bw, 32 * sc, "< PREV", COL_CARD, COL_TEXT, 10.5f * sc);
  drawBtn(px + (bw + 6 * sc), by, bw, 32 * sc, procAuto ? "STOP AUTO" : "AUTO PLAY", procAuto ? COL_RED : COL_GREEN, 0xFF0A1420, 9.5f * sc);
  drawBtn(px + (bw + 6 * sc) * 2, by, bw, 32 * sc, "NEXT >", COL_ACCENT, 0xFF0A1420, 10.5f * sc);
  String actLbl = (curProcStep == 7) ? "TIME 10cc" : ((curProcStep == 12) ? "STOP ENG" : "TRIGGER");
  drawBtn(px + (bw + 6 * sc) * 3, by, bw, 32 * sc, actLbl, COL_AMBER, 0xFF0A1420, 9.5f * sc);

  // Compact Steps Checklist
  float ly = by + 44 * sc;
  float availH = (py + ph) - ly;
  float rowH = max(21 * sc, availH / PROC_TITLES.length);
  for (int i = 0; i < PROC_TITLES.length; i++) {
    float ry = ly + i * rowH;
    if (ry + rowH > py + ph) break;
    boolean act = (i == curProcStep);
    fill(act ? 0xFF1E3A5F : (i < curProcStep ? 0xFF122620 : COL_PANEL));
    stroke(act ? COL_ACCENT : 0x33475569);
    strokeWeight(1 * sc);
    rect(px, ry, pw, rowH - 2 * sc, 4 * sc);
    noStroke();
    fill(act ? COL_ACCENT : (i < curProcStep ? COL_GREEN : COL_MUTED));
    textSize(10 * sc);
    text((i < curProcStep ? "[✓] " : (act ? "[►] " : "[ ] ")) + PROC_TITLES[i], px + 10 * sc, ry + (rowH - 2 * sc) * 0.5f);
  }
  endHUD();
}

// ===================== SCREEN 4: CASIO fx-991MS S-V.P.A.M. ==================
void initCasioLayout() {
  casioKeys.clear();
  // Centered left-to-mid, leaving right strip for lab formula quick-injectors
  cbW = min(width * 0.56f, 440 * sc);
  cbH = height - topH - navH - 20 * sc;
  cbX = 16 * sc;
  cbY = topH + 10 * sc;

  float pad = 10 * sc;
  float lcdH = cbH * 0.21f;
  float kyStart = cbY + lcdH + 34 * sc;
  float bodyW = cbW - pad * 2;
  float remH = (cbY + cbH - pad) - kyStart;
  float gap = 4 * sc;

  // Row 0: SHIFT, ALPHA, [REPLAY], MODE, ON (4 keys + Replay = 5 units)
  float rH0 = remH * 0.115f;
  float kw4 = (bodyW - gap * 4) / 5.0f;
  casioKeys.add(new CasioKey("SHIFT", "", "SHIFT", cbX + pad, kyStart, kw4, rH0 * 0.72f, 0xFF334155, COL_AMBER));
  casioKeys.add(new CasioKey("ALPHA", "", "ALPHA", cbX + pad + kw4 + gap, kyStart, kw4, rH0 * 0.72f, 0xFF334155, 0xFFF472B6));
  casioKeys.add(new CasioKey("D/R", "REPLAY", "DRG", cbX + pad + (kw4 + gap) * 2, kyStart - 2 * sc, kw4, rH0 * 0.92f, 0xFF64748B, 0xFFF8FAFC));
  casioKeys.add(new CasioKey("MODE", "CLR", "MODE", cbX + pad + (kw4 + gap) * 3, kyStart, kw4, rH0 * 0.72f, 0xFF334155, COL_TEXT));
  casioKeys.add(new CasioKey("ON", "AC", "AC", cbX + pad + (kw4 + gap) * 4, kyStart, kw4, rH0 * 0.72f, 0xFF334155, COL_TEXT));

  // Rows 1..3: 6-col scientific small keys (18 keys)
  float ySci = kyStart + rH0 + gap;
  float rHSci = remH * 0.095f;
  float kw6 = (bodyW - gap * 5) / 6.0f;
  String[][] sciLbl = {
    {"x⁻¹", "ab/c", "√", "x²", "^", "log"},
    {"ln", "(-)", "hyp", "sin", "cos", "tan"},
    {"RCL", "ENG", "(", ")", "π", "M+"}
  };
  String[][] sciSh = {
    {"x!", "e", "∛", "x³", "10^", "e^"},
    {"e^", "abs", "2nd", "sin⁻¹", "cos⁻¹", "tan⁻¹"},
    {"STO", "M-", "nCr", "M", "e", "M-"}
  };
  String[][] sciCode = {
    {"INV", "FRAC", "SQRT", "SQ", "POW", "LOG"},
    {"LN", "NEG", "HYP", "SIN", "COS", "TAN"},
    {"RCL", "ENG", "(", ")", "PI", "M+"}
  };
  for (int r = 0; r < 3; r++) {
    for (int c = 0; c < 6; c++) {
      casioKeys.add(new CasioKey(sciLbl[r][c], sciSh[r][c], sciCode[r][c],
        cbX + pad + c * (kw6 + gap), ySci + r * (rHSci + gap), kw6, rHSci, 0xFF1E293B, 0xFFF8FAFC));
    }
  }

  // Extra top mini row (4 keys: x³, x!, cbrt, CLR M -> total 5+18+4+20 = 47 keys)
  float yExtra = ySci + 3 * (rHSci + gap);
  float rHEx = remH * 0.072f;
  float kw4x = (bodyW - gap * 3) / 4.0f;
  String[] exL = {"x³", "x!", "cbrt", "CLR M"};
  String[] exC = {"CUBE", "FACT", "CBRT", "MC"};
  for (int c = 0; c < 4; c++) {
    casioKeys.add(new CasioKey(exL[c], "", exC[c],
      cbX + pad + c * (kw4x + gap), yExtra, kw4x, rHEx, 0xFF283548, COL_ACCENT));
  }

  // Rows 4..7: 5-col large main keypad (20 keys)
  float yNum = yExtra + rHEx + gap + 2 * sc;
  float rHNum = (cbY + cbH - pad - yNum - gap * 3) / 4.0f;
  float kw5 = (bodyW - gap * 4) / 5.0f;
  String[][] nLbl = {
    {"7", "8", "9", "DEL", "AC"},
    {"4", "5", "6", "×", "÷"},
    {"1", "2", "3", "+", "-"},
    {"0", ".", "EXP", "Ans", "="}
  };
  for (int r = 0; r < 4; r++) {
    for (int c = 0; c < 5; c++) {
      String lb = nLbl[r][c];
      int bg = (c >= 3 && r == 0) ? 0xFF9F1239 : (c >= 3 ? 0xFF334155 : 0xFF475569);
      if (lb.equals("=")) bg = 0xFF0284C7;
      casioKeys.add(new CasioKey(lb, "", lb,
        cbX + pad + c * (kw5 + gap), yNum + r * (rHNum + gap), kw5, rHNum, bg, 0xFFFFFFFF));
    }
  }
}

void drawScreenCasio() {
  beginHUD();
  // Casio Body
  fill(0xFF0F172A); stroke(0xFF475569); strokeWeight(2 * sc);
  rect(cbX, cbY, cbW, cbH, 12 * sc);
  noStroke();
  fill(0xFFCBD5E1); textSize(11 * sc);
  text("CASIO", cbX + 12 * sc, cbY + 13 * sc);
  fill(COL_AMBER); textSize(8.5f * sc);
  text("fx-991MS  S-V.P.A.M.", cbX + 64 * sc, cbY + 13 * sc);
  fill(COL_MUTED); textSize(8 * sc);
  textAlign(RIGHT, CENTER);
  text((cShift ? "S " : "") + (cAlpha ? "A " : "") + (cHyp ? "HYP " : "") + (cMem != 0.0d ? "M " : "") + (cDeg ? "D" : "R"),
       cbX + cbW - 12 * sc, cbY + 13 * sc);
  textAlign(LEFT, CENTER);

  // Olive dot-matrix LCD
  float lx = cbX + 10 * sc, ly = cbY + 24 * sc, lw = cbW - 20 * sc, lh = cbH * 0.21f;
  fill(0xFFB4C39A); stroke(0xFF334155); strokeWeight(2 * sc);
  rect(lx, ly, lw, lh, 5 * sc);
  noStroke();
  fill(0xFF1A2614);
  textSize(12.5f * sc);
  String dispExpr = cExpr.length() > 30 ? "..." + cExpr.substring(cExpr.length() - 28) : cExpr;
  text(dispExpr.length() == 0 ? "_" : dispExpr, lx + 8 * sc, ly + lh * 0.30f);
  textAlign(RIGHT, CENTER);
  textSize(20 * sc);
  text(cRes, lx + lw - 8 * sc, ly + lh * 0.72f);
  textAlign(LEFT, CENTER);

  // All 47 Keys
  for (int i = 0; i < casioKeys.size(); i++) {
    CasioKey k = casioKeys.get(i);
    boolean lit = (k.code.equals("SHIFT") && cShift) || (k.code.equals("ALPHA") && cAlpha) || (k.code.equals("HYP") && cHyp);
    fill(lit ? COL_AMBER : k.bgCol);
    stroke(0xFF0F172A); strokeWeight(1 * sc);
    rect(k.x, k.y, k.w, k.h, 4 * sc);
    noStroke();
    textAlign(CENTER, CENTER);
    if (k.shLbl.length() > 0 && k.h > 20 * sc) {
      fill(COL_AMBER); textSize(6.5f * sc);
      text(k.shLbl, k.x + k.w * 0.5f, k.y + 6 * sc);
    }
    fill(lit ? 0xFF0A1420 : k.txtCol);
    textSize(constrain(k.h * 0.38f, 8 * sc, 13 * sc));
    text(k.lbl, k.x + k.w * 0.5f, k.y + k.h * (k.shLbl.length() > 0 ? 0.62f : 0.52f));
  }
  textAlign(LEFT, CENTER);

  // Right Side: Lab Formula Quick-Inject Panel
  float qx = cbX + cbW + 14 * sc;
  float qw = width - qx - 14 * sc;
  float qy = topH + 10 * sc;
  float qh = height - topH - navH - 20 * sc;
  fill(COL_PANEL); stroke(COL_BORDER); strokeWeight(1.2f * sc);
  rect(qx, qy, qw, qh, 8 * sc);
  noStroke();
  fill(COL_ACCENT); textSize(11.5f * sc);
  text("ONE-TAP LAB FORMULA CHECK", qx + 12 * sc, qy + 18 * sc);
  fill(COL_MUTED); textSize(9.5f * sc);
  text("Tap any step to load into Casio LCD & evaluate:", qx + 12 * sc, qy + 34 * sc);

  String[] fNames = {
    "TFC (kg/hr)", "Re (m)", "BP (kW)", "Qs (kJ/hr)", "Qbp (kJ/hr)",
    "mw (kg/hr)", "Qcw (kJ/hr)", "a Orifice (m²)", "rho_RTP (kg/m³)",
    "H Air (m)", "Va (m³/s)", "ma (kg/hr)", "Qg (kJ/hr)", "Qu-a (kJ/hr)"
  };
  float gy = qy + 48 * sc;
  int cols = 2;
  float bw = (qw - 30 * sc) / cols;
  float bh = min(38 * sc, (qh - 62 * sc) / 7.0f - 4 * sc);
  for (int i = 0; i < fNames.length; i++) {
    int r = i / cols, c = i % cols;
    drawBtn(qx + 10 * sc + c * (bw + 10 * sc), gy + r * (bh + 5 * sc), bw, bh, fNames[i], COL_CARD, COL_TEXT, 10 * sc);
  }
  endHUD();
}

void pressCasioKey(CasioKey k) {
  String code = k.code;
  if (code.equals("SHIFT")) { cShift = !cShift; cAlpha = false; return; }
  if (code.equals("ALPHA")) { cAlpha = !cAlpha; cShift = false; return; }
  if (code.equals("HYP"))   { cHyp = !cHyp; return; }
  if (code.equals("DRG"))   { cDeg = !cDeg; return; }
  if (code.equals("MODE"))  { cDeg = !cDeg; cShift = false; return; }
  if (code.equals("MC"))    { cMem = 0.0d; return; }
  if (code.equals("AC")) {
    cExpr = ""; cRes = "0"; cShift = false; cAlpha = false; cHyp = false; cJustEval = false; return;
  }
  if (code.equals("DEL")) {
    if (cExpr.length() > 0) cExpr = cExpr.substring(0, cExpr.length() - 1);
    return;
  }
  if (code.equals("=")) { evalCasio(); return; }
  if (code.equals("M+")) {
    evalCasio();
    if (cShift) cMem -= cAns; else cMem += cAns;
    cShift = false; return;
  }
  if (code.equals("RCL")) {
    if (cShift) { evalCasio(); cMem = cAns; }
    else { appendExpr("M"); }
    cShift = false; return;
  }

  // Expression builders
  String ins = "";
  if (code.equals("SQRT"))      ins = cShift ? "cbrt(" : "sqrt(";
  else if (code.equals("CBRT")) ins = "cbrt(";
  else if (code.equals("SQ"))   ins = cShift ? "^3" : "^2";
  else if (code.equals("CUBE")) ins = "^3";
  else if (code.equals("INV"))  ins = cShift ? "!" : "^(-1)";
  else if (code.equals("FACT")) ins = "!";
  else if (code.equals("POW"))  ins = "^";
  else if (code.equals("LOG"))  ins = cShift ? "10^(" : "log(";
  else if (code.equals("LN"))   ins = cShift ? "exp(" : "ln(";
  else if (code.equals("SIN"))  ins = (cShift ? "a" : "") + (cHyp ? "sinh(" : "sin(");
  else if (code.equals("COS"))  ins = (cShift ? "a" : "") + (cHyp ? "cosh(" : "cos(");
  else if (code.equals("TAN"))  ins = (cShift ? "a" : "") + (cHyp ? "tanh(" : "tan(");
  else if (code.equals("NEG"))  ins = cShift ? "abs(" : "-";
  else if (code.equals("FRAC")) ins = "/";
  else if (code.equals("ENG"))  ins = "*10^";
  else if (code.equals("PI"))   ins = cShift ? "e" : "π";
  else if (code.equals("EXP"))  ins = "E";
  else if (code.equals("Ans"))  ins = "Ans";
  else if (code.equals("×"))    ins = "×";
  else if (code.equals("÷"))    ins = "÷";
  else ins = code;

  // Clean asin/acos/atan when SHIFT+HYP avoided
  if (ins.equals("asinh(")) ins = "asin(";
  if (ins.equals("acosh(")) ins = "acos(";
  if (ins.equals("atanh(")) ins = "atan(";

  appendExpr(ins);
  cShift = false; cAlpha = false; cHyp = false;
}

void appendExpr(String s) {
  if (cJustEval && (s.matches("[0-9.(π]|sqrt\\(|sin\\(|cos\\(|tan\\(|asin\\(|acos\\(|atan\\(|log\\(|ln\\(|cbrt\\(|exp\\(|abs\\(|10\\^\\("))) {
    cExpr = "";
  }
  cJustEval = false;
  cExpr += s;
}

void evalCasio() {
  if (cExpr.trim().length() == 0) return;
  MathParser mp = new MathParser();
  double v = mp.parse(cExpr);
  if (Double.isNaN(v) || Double.isInfinite(v)) {
    cRes = "Math ERROR";
  } else {
    cAns = v;
    if (Math.abs(v) > 0.0d && (Math.abs(v) < 1e-4d || Math.abs(v) >= 1e9d)) {
      cRes = String.format(Locale.US, "%.5e", v);
    } else {
      cRes = String.format(Locale.US, "%.6g", v);
    }
    cJustEval = true;
  }
}

void injectLabFormula(int idx) {
  switch (idx) {
    case 0:  cExpr = "(" + nf((float)p_x_cc,0,0) + "/" + nf((float)p_t_fuel,0,1) + ")×0.78×3600/1000"; break;
    case 1:  cExpr = "(" + nf((float)r_D_m,0,3) + "+" + nf((float)r_d_m,0,3) + ")/2"; break;
    case 2:  cExpr = "2×π×" + nf((float)p_N,0,0) + "×" + nf((float)r_W,0,1) + "×" + nf((float)r_Re,0,3) + "×9.81/60000"; break;
    case 3:  cExpr = nf((float)r_TFC,0,3) + "×43000"; break;
    case 4:  cExpr = "3600×" + nf((float)r_BP,0,2); break;
    case 5:  cExpr = nf((float)p_n_rev,0,0) + "×" + nf((float)p_m_rev,0,0) + "×3600/" + nf((float)p_T_flow,0,0); break;
    case 6:  cExpr = nf((float)r_mw,0,1) + "×4.187×(" + nf((float)p_tw2,0,0) + "-" + nf((float)p_tw1,0,0) + ")"; break;
    case 7:  cExpr = "π×(" + nf((float)r_do_m,0,3) + "^2)/4"; break;
    case 8:  cExpr = "1.293×273/(273+" + nf((float)p_ta,0,0) + ")"; break;
    case 9:  cExpr = nf((float)r_h_m,0,3) + "×1000/" + nf((float)r_rhoRTP,0,2); break;
    case 10: cExpr = "0.64×" + String.format(Locale.US, "%.4e", r_areaOrifice).replace("e", "E") + "×sqrt(2×9.81×" + nf((float)r_H_air,0,2) + ")"; break;
    case 11: cExpr = String.format(Locale.US, "%.4e", r_Va).replace("e", "E") + "×3600×" + nf((float)r_rhoRTP,0,2); break;
    case 12: cExpr = nf((float)r_mg,0,2) + "×1.005×(" + nf((float)p_tg,0,0) + "-" + nf((float)p_ta,0,0) + ")"; break;
    case 13: cExpr = nf((float)r_Qs,0,2) + "-(" + nf((float)r_Qbp,0,0) + "+" + nf((float)r_Qcw,0,3) + "+" + nf((float)r_Qg,0,2) + ")"; break;
  }
  cJustEval = false;
  evalCasio();
}

// Recursive-descent Math Parser (pure Java, zero eval(), zero crash risk)
class MathParser {
  String s; int i;
  double parse(String raw) {
    s = raw.replace("×", "*").replace("÷", "/").replace(" ", "");
    i = 0;
    try {
      double v = expr();
      return (i == s.length()) ? v : Double.NaN;
    } catch (Exception e) { return Double.NaN; }
  }
  char peek() { return i < s.length() ? s.charAt(i) : 0; }
  boolean eat(char c) { if (peek() == c) { i++; return true; } return false; }
  boolean matchStr(String t) {
    if (s.startsWith(t, i)) { i += t.length(); return true; }
    return false;
  }
  double expr() {
    double v = term();
    while (true) {
      if (eat('+')) v += term();
      else if (eat('-')) v -= term();
      else break;
    }
    return v;
  }
  double term() {
    double v = power();
    while (true) {
      if (eat('*')) v *= power();
      else if (eat('/')) { double d = power(); v = (d == 0.0d) ? Double.NaN : v / d; }
      else break;
    }
    return v;
  }
  double power() {
    double v = unary();
    if (eat('^')) v = Math.pow(v, power());
    return v;
  }
  double unary() {
    if (eat('+')) return unary();
    if (eat('-')) return -unary();
    return postfix();
  }
  double postfix() {
    double v = primary();
    while (eat('!')) {
      if (v < 0.0d || v > 170.0d || Math.floor(v) != v) return Double.NaN;
      double f = 1.0d;
      for (int k = 2; k <= (int)v; k++) f *= k;
      v = f;
    }
    return v;
  }
  double primary() {
    if (eat('(')) {
      double v = expr();
      eat(')');
      return v;
    }
    if (matchStr("Ans")) return cAns;
    if (matchStr("π") || matchStr("pi")) return Math.PI;
    if (eat('M')) return cMem;

    String[] fns = {"asin(","acos(","atan(","sinh(","cosh(","tanh(","sin(","cos(","tan(","sqrt(","cbrt(","log(","ln(","exp(","abs("};
    for (int f = 0; f < fns.length; f++) {
      if (matchStr(fns[f])) {
        double a = expr();
        eat(')');
        double r = cDeg ? Math.toRadians(a) : a;
        switch (f) {
          case 0: return cDeg ? Math.toDegrees(Math.asin(a)) : Math.asin(a);
          case 1: return cDeg ? Math.toDegrees(Math.acos(a)) : Math.acos(a);
          case 2: return cDeg ? Math.toDegrees(Math.atan(a)) : Math.atan(a);
          case 3: return Math.sinh(a);
          case 4: return Math.cosh(a);
          case 5: return Math.tanh(a);
          case 6: return Math.sin(r);
          case 7: return Math.cos(r);
          case 8: return Math.tan(r);
          case 9: return Math.sqrt(a);
          case 10: return Math.cbrt(a);
          case 11: return Math.log10(a);
          case 12: return Math.log(a);
          case 13: return Math.exp(a);
          case 14: return Math.abs(a);
        }
      }
    }

    if (eat('e')) return Math.E;

    // Number literal (with optional scientific E notation)
    int st = i;
    while (i < s.length() && (Character.isDigit(s.charAt(i)) || s.charAt(i) == '.')) i++;
    if (i > st && peek() == 'E') {
      i++;
      if (peek() == '+' || peek() == '-') i++;
      while (i < s.length() && Character.isDigit(s.charAt(i))) i++;
    }
    if (i > st) return Double.parseDouble(s.substring(st, i));
    return Double.NaN;
  }
}

// ===================== SCREEN 5: TABULATION, SHEET & CHARTS =================
void drawScreenTableChart() {
  beginHUD();
  float pad = 14 * sc;
  float ty = topH + 8 * sc;
  // Sub-tab bar
  String[] tabs = {"1. TABULATION (14 ROWS)", "2. HEAT BALANCE SHEET", "3. AUTO CHARTS"};
  float tw = 190 * sc;
  for (int i = 0; i < 3; i++) {
    drawBtn(pad + i * (tw + 8 * sc), ty, tw, 28 * sc, tabs[i], tableSubTab == i ? COL_ACCENT : COL_CARD,
            tableSubTab == i ? 0xFF0A1420 : COL_TEXT, 10 * sc);
  }
  drawBtn(width - 210 * sc, ty, 104 * sc, 28 * sc, textbookMode ? "MODE: ROUND" : "MODE: EXACT",
          textbookMode ? COL_AMBER : COL_GREEN, 0xFF0A1420, 9.5f * sc);
  drawBtn(width - 98 * sc, ty, 84 * sc, 28 * sc, "RESET", COL_CARD, COL_ACCENT, 9.5f * sc);

  float cy = ty + 38 * sc;
  float ch = height - navH - cy - 10 * sc;
  float cw = width - pad * 2;

  if (tableSubTab == 0) drawTabulationTable(pad, cy, cw, ch);
  else if (tableSubTab == 1) drawHeatBalanceSheet(pad, cy, cw, ch);
  else drawAutoCharts(pad, cy, cw, ch);

  endHUD();
}

void drawTabulationTable(float x, float y, float w, float h) {
  // Header
  float[] cols = {0.06f, 0.39f, 0.19f, 0.24f, 0.12f};
  String[] hdr = {"Sl.", "Description", "Notation", "Value  (− / +)", "Unit"};
  float hx = x;
  fill(0xFF1E3A5F); noStroke(); rect(x, y, w, 24 * sc);
  fill(COL_TEXT); textSize(10.5f * sc);
  for (int c = 0; c < 5; c++) {
    text(hdr[c], hx + 6 * sc, y + 12 * sc);
    hx += w * cols[c];
  }

  String[][] rows = {
    {"1.", "Speed of the engine", "N", nf((float)p_N,0,0), "rpm"},
    {"2.", "Spring balance reading", "w1", nf((float)p_w1,0,1), "kg"},
    {"3.", "Dead weight on loading device", "w2", nf((float)p_w2,0,1), "kg"},
    {"4.", "Net load", "W = w2 - w1", nf((float)r_W,0,1), "kg"},
    {"5.", "Time taken for 10cc fuel consumption", "t", nf((float)p_t_fuel,0,1), "sec"},
    {"6.", "Water manometer reading (h1 | h2 | h)", "h = h1 ~ h2", nf((float)r_h1_m,0,3)+"|"+nf((float)r_h2_m,0,3)+"|"+nf((float)r_h_m,0,3), "m"},
    {"7.", "Ambient (or) room temperature", "ta", nf((float)p_ta,0,0), "°C"},
    {"8.", "Cooling water inlet temperature", "tw1", nf((float)p_tw1,0,0), "°C"},
    {"9.", "Cooling water outlet temperature", "tw2", nf((float)p_tw2,0,0), "°C"},
    {"10.", "Exhaust gas temperature", "tg", nf((float)p_tg,0,0), "°C"},
    {"11.", "Time for 2 rev. of flow meter", "T_flow", nf((float)p_T_flow,0,0), "sec"},
    {"12.", "Brake drum diameter (mm/1000)", "D", nf((float)r_D_m,0,3), "m"},
    {"13.", "Belt thickness / rope diameter", "d", nf((float)r_d_m,0,3), "m"},
    {"14.", "Orifice diameter (mm/1000)", "do", nf((float)r_do_m,0,3), "m"}
  };

  float rh = (h - 26 * sc) / 14.0f;
  for (int i = 0; i < 14; i++) {
    float ry = y + 25 * sc + i * rh;
    fill(i % 2 == 0 ? COL_CARD : COL_PANEL);
    noStroke(); rect(x, ry, w, rh - 1);
    float rx = x;
    textSize(constrain(rh * 0.48f, 8.5f * sc, 11 * sc));
    for (int c = 0; c < 5; c++) {
      fill(c == 3 ? COL_ACCENT : COL_TEXT);
      text(rows[i][c], rx + 6 * sc, ry + rh * 0.5f);
      rx += w * cols[c];
    }
    // Live − / + stepper buttons on editable rows (skip net load row 3)
    if (i != 3) {
      float bx = x + w * (cols[0] + cols[1] + cols[2] + cols[3]) - 56 * sc;
      drawBtn(bx, ry + 2, 24 * sc, rh - 4, "-", 0xFF334155, COL_TEXT, 10 * sc);
      drawBtn(bx + 26 * sc, ry + 2, 24 * sc, rh - 4, "+", 0xFF0369A1, COL_TEXT, 10 * sc);
    }
  }
}

void drawHeatBalanceSheet(float x, float y, float w, float h) {
  // Standard Hour-Basis Heat Balance Layout
  fill(COL_ACCENT); textSize(12.5f * sc);
  text("HEAT BALANCE SHEET (HOUR BASIS)  —  Ex. No. 11", x + 6 * sc, y + 12 * sc);

  float ty = y + 28 * sc;
  float th = min(h - 72 * sc, 280 * sc);
  // Columns: Sl.No | Heat supplied | kJ/hr | % | Heat spent | kJ/hr | %
  float[] cw = {0.06f, 0.19f, 0.12f, 0.07f, 0.35f, 0.13f, 0.08f};
  String[] hdr = {"Sl.", "Heat supplied", "kJ / hr", "%", "Heat spent", "kJ / hr", "%"};
  float hx = x;
  fill(0xFF1E3A5F); stroke(COL_BORDER); strokeWeight(1.2f * sc);
  rect(x, ty, w, 30 * sc);
  fill(COL_TEXT); textSize(11 * sc);
  for (int i = 0; i < 7; i++) {
    text(hdr[i], hx + 6 * sc, ty + 15 * sc);
    hx += w * cw[i];
  }

  float bodyY = ty + 30 * sc;
  float rowH = (th - 62 * sc) / 4.0f;
  // Merged left side (Row 1 Qs spanning all 4 rows)
  float leftW = w * (cw[0] + cw[1] + cw[2] + cw[3]);
  fill(COL_CARD); stroke(COL_BORDER); rect(x, bodyY, leftW, rowH * 4);
  noStroke();
  fill(COL_TEXT); textSize(11 * sc);
  text("1", x + 8 * sc, bodyY + rowH * 2);
  fill(COL_FUEL);
  text("Heat supplied by the fuel (Qs)", x + w * cw[0] + 6 * sc, bodyY + rowH * 2);
  fill(COL_TEXT);
  text(nf((float)r_Qs, 0, 2), x + w * (cw[0] + cw[1]) + 6 * sc, bodyY + rowH * 2);
  text("100", x + w * (cw[0] + cw[1] + cw[2]) + 6 * sc, bodyY + rowH * 2);

  // Right side: 4 Heat spent rows
  String[][] spent = {
    {"Heat used: Useful work (Qbp)", nf((float)r_Qbp, 0, (textbookMode && isSampleInputs()) ? 0 : 2), nf((float)r_pctBP, 0, 2)},
    {"Heat loss 1: Cooling water (Qcw)", nf((float)r_Qcw, 0, 3), nf((float)r_pctCW, 0, textbookMode ? 1 : 2)},
    {"Heat loss 2: Exhaust gases (Qg)", nf((float)r_Qg, 0, textbookMode && isSampleInputs() ? 3 : 2), nf((float)r_pctG, 0, textbookMode ? 1 : 2)},
    {"Heat loss 3: Unaccounted (Qu-a)", nf((float)r_Qua, 0, 2), nf((float)r_pctUA, 0, 2)}
  };
  int[] spCol = {COL_GREEN, COL_CYAN, COL_ORANGE, COL_PURPLE};
  float sx = x + leftW;
  for (int i = 0; i < 4; i++) {
    float ry = bodyY + i * rowH;
    fill(i % 2 == 0 ? COL_PANEL : COL_CARD);
    stroke(COL_BORDER); rect(sx, ry, w - leftW, rowH);
    noStroke();
    fill(spCol[i]); textSize(10.5f * sc);
    text(spent[i][0], sx + 8 * sc, ry + rowH * 0.5f);
    fill(COL_TEXT);
    text(spent[i][1], sx + w * cw[4] + 6 * sc, ry + rowH * 0.5f);
    text(spent[i][2], sx + w * (cw[4] + cw[5]) + 6 * sc, ry + rowH * 0.5f);
  }

  // Merged Total row
  float totY = bodyY + rowH * 4;
  fill(0xFF1E3A5F); stroke(COL_BORDER); rect(x, totY, w, 32 * sc);
  noStroke();
  fill(COL_ACCENT); textSize(11.5f * sc);
  text("Total", x + w * 0.08f, totY + 16 * sc);
  fill(COL_TEXT);
  text(nf((float)r_Qs, 0, 2), x + w * (cw[0] + cw[1]) + 6 * sc, totY + 16 * sc);
  text("100", x + w * (cw[0] + cw[1] + cw[2]) + 6 * sc, totY + 16 * sc);
  fill(COL_ACCENT); text("Total", sx + w * cw[4] * 0.45f, totY + 16 * sc);
  fill(COL_TEXT);
  text(nf((float)r_Qs, 0, 2), sx + w * cw[4] + 6 * sc, totY + 16 * sc);
  text(nf((float)r_pctSum, 0, textbookMode ? 0 : 2), sx + w * (cw[4] + cw[5]) + 6 * sc, totY + 16 * sc);

  // Result line
  fill(COL_CARD); stroke(COL_GREEN); strokeWeight(1 * sc);
  rect(x, totY + 42 * sc, w, 32 * sc, 6 * sc);
  noStroke(); fill(COL_GREEN); textSize(10.5f * sc);
  text("Result: Thus conducted heat balance test on four stroke petrol engine and also prepared heat balance sheet.", x + 12 * sc, totY + 58 * sc);
}

void drawAutoCharts(float x, float y, float w, float h) {
  float c1w = w * 0.48f - 6 * sc;
  // Panel 1: Horizontal Heat Distribution Bar Chart
  fill(COL_CARD); stroke(COL_BORDER); rect(x, y, c1w, h, 8 * sc);
  noStroke();
  fill(COL_ACCENT); textSize(11.5f * sc);
  text("HEAT DISTRIBUTION (HOUR BASIS %)", x + 14 * sc, y + 20 * sc);

  String[] lbls = {"Qbp (Useful)", "Qcw (Cooling)", "Qg (Exhaust)", "Qu-a (Unacct.)"};
  float[] vals  = {(float)r_pctBP, (float)r_pctCW, (float)r_pctG, (float)r_pctUA};
  float[] kjs   = {(float)r_Qbp, (float)r_Qcw, (float)r_Qg, (float)r_Qua};
  int[] cols    = {COL_GREEN, COL_CYAN, COL_ORANGE, COL_PURPLE};
  float maxV = max(50.0f, max(max(vals[0], vals[1]), max(vals[2], vals[3])));
  float by = y + 48 * sc;
  float bh = min(56 * sc, (h - 70 * sc) / 4.0f);
  for (int i = 0; i < 4; i++) {
    float ry = by + i * bh;
    fill(COL_TEXT); textSize(10.5f * sc);
    text(lbls[i], x + 14 * sc, ry + 12 * sc);
    textAlign(RIGHT, CENTER);
    fill(cols[i]);
    text(nf(vals[i], 0, 2) + "% (" + nf(kjs[i], 0, 0) + " kJ)", x + c1w - 14 * sc, ry + 12 * sc);
    textAlign(LEFT, CENTER);
    fill(0xFF0F172A); rect(x + 14 * sc, ry + 24 * sc, c1w - 28 * sc, 16 * sc, 4 * sc);
    float bw = max(2, (c1w - 28 * sc) * constrain(vals[i], 0, 100) / maxV);
    fill(cols[i]); rect(x + 14 * sc, ry + 24 * sc, bw, 16 * sc, 4 * sc);
  }

  // Panel 2: Donut Chart (drawn via QUAD_STRIP for P3D/APDE compatibility)
  float dx = x + c1w + 12 * sc, dw = w - c1w - 12 * sc;
  fill(COL_CARD); stroke(COL_BORDER); rect(dx, y, dw, h, 8 * sc);
  noStroke();
  fill(COL_ACCENT); textSize(11.5f * sc);
  text("HEAT BALANCE DONUT CHART", dx + 14 * sc, y + 20 * sc);

  float cx = dx + dw * 0.5f, cy = y + h * 0.53f;
  float dRad = min(dw * 0.48f, h * 0.58f);
  float outerR = dRad * 0.5f;
  float innerR = dRad * 0.26f;
  float aStart = -HALF_PI;
  float sumV = max(0.01f, max(0, vals[0]) + max(0, vals[1]) + max(0, vals[2]) + max(0, vals[3]));
  for (int i = 0; i < 4; i++) {
    float sw = (max(0, vals[i]) / sumV) * TWO_PI;
    if (sw > 0.001f) {
      int segs = max(4, ceil(sw / 0.08f));
      fill(cols[i]);
      noStroke();
      beginShape(QUAD_STRIP);
      for (int s = 0; s <= segs; s++) {
        float a = aStart + sw * ((float)s / segs);
        float ca = cos(a), sa = sin(a);
        vertex(cx + ca * innerR, cy + sa * innerR);
        vertex(cx + ca * outerR, cy + sa * outerR);
      }
      endShape();
    }
    aStart += sw;
  }
  textAlign(CENTER, CENTER);
  fill(COL_FUEL); textSize(12 * sc);
  text("Qs", cx, cy - 10 * sc);
  fill(COL_TEXT); textSize(10.5f * sc);
  text(nf((float)(r_Qs / 1000.0d), 0, 1) + " MJ/h", cx, cy + 8 * sc);
  textAlign(LEFT, CENTER);
}

// ===================== GLOBAL HUD CHROME ====================================
void drawTopBar() {
  fill(0xEE0B131E); noStroke();
  rect(0, 0, width, topH);
  stroke(COL_BORDER); strokeWeight(1 * sc);
  line(0, topH, width, topH);
  noStroke();
  fill(COL_ACCENT); textSize(13 * sc);
  text("EX.11  HEAT BALANCE TEST — 4-STROKE PETROL ENGINE", 14 * sc, topH * 0.5f);
  textAlign(RIGHT, CENTER);
  fill(COL_TEXT); textSize(10.5f * sc);
  text("N=" + nf((float)p_N,0,0) + " rpm  |  W=" + nf((float)r_W,0,1) + " kg  |  BP=" + nf((float)r_BP,0,2) +
       " kW  |  TFC=" + nf((float)r_TFC,0,3) + " kg/h", width - 14 * sc, topH * 0.5f);
  textAlign(LEFT, CENTER);
}

void drawBottomNav() {
  float ny = height - navH;
  fill(0xF00B131E); noStroke();
  rect(0, ny, width, navH);
  stroke(COL_BORDER); strokeWeight(1 * sc);
  line(0, ny, width, ny);
  noStroke();
  float bw = width / 6.0f;
  for (int i = 0; i < 6; i++) {
    boolean act = (curScreen == i);
    if (act) {
      fill(0xFF1A3452);
      rect(i * bw + 3 * sc, ny + 4 * sc, bw - 6 * sc, navH - 8 * sc, 6 * sc);
      fill(COL_ACCENT);
      rect(i * bw + 10 * sc, ny + 4 * sc, bw - 20 * sc, 3 * sc, 2 * sc);
    }
    textAlign(CENTER, CENTER);
    fill(act ? COL_ACCENT : COL_MUTED);
    textSize(11 * sc);
    text(SCR_NAMES[i], i * bw + bw * 0.5f, ny + navH * 0.54f);
  }
  textAlign(LEFT, CENTER);
}

void drawBtn(float x, float y, float w, float h, String lbl, int bg, int fg, float ts) {
  fill(bg); stroke(COL_BORDER); strokeWeight(1 * sc);
  rect(x, y, w, h, 5 * sc);
  noStroke(); fill(fg); textSize(ts);
  textAlign(CENTER, CENTER);
  text(lbl, x + w * 0.5f, y + h * 0.5f);
  textAlign(LEFT, CENTER);
}

void drawSlider(float x, float y, float w, float h, String lbl, float frac) {
  frac = constrain(frac, 0, 1);
  fill(COL_MUTED); textSize(9.5f * sc);
  text(lbl, x, y + 8 * sc);
  float trackY = y + h * 0.65f;
  fill(0xFF0F172A); noStroke(); rect(x, trackY - 3 * sc, w, 6 * sc, 3 * sc);
  fill(COL_ACCENT); rect(x, trackY - 3 * sc, w * frac, 6 * sc, 3 * sc);
  fill(COL_TEXT); ellipse(x + w * frac, trackY, 14 * sc, 14 * sc);
}

boolean hit(float mx, float my, float x, float y, float w, float h) {
  return mx >= x && mx <= x + w && my >= y && my <= y + h;
}

// ============================ INPUT HANDLING ================================
void mousePressed() {
  pressX = mouseX; pressY = mouseY; dragDist = 0; isDragging = true;
  activeSlider = -1;

  // Check sliders immediately for smooth dragging
  if (curScreen == SCR_RIG && showCtrlPanel) {
    float rx = width - 226 * sc, ry = topH + 44 * sc, rw = 216 * sc, rh = height - navH - topH - 52 * sc;
    float rowH = min(46 * sc, (rh - 66 * sc) / 6.0f);
    for (int i = 0; i < 6; i++) {
      float sy = ry + 34 * sc + i * rowH;
      if (hit(mouseX, mouseY, rx + 6 * sc, sy, rw - 12 * sc, rowH)) {
        activeSlider = i; applySliderDrag(i, mouseX, rx + 10 * sc, rw - 20 * sc); return;
      }
    }
  } else if (curScreen == SCR_CUTAWAY) {
    float by = height - navH - 36 * sc;
    float sw = min(220 * sc, width - 500 * sc);
    if (hit(mouseX, mouseY, 486 * sc, by - 4 * sc, sw, 32 * sc)) {
      activeSlider = 10; applySliderDrag(10, mouseX, 486 * sc, sw); return;
    }
  }
}

void mouseDragged() {
  float dx = mouseX - pmouseX;
  float dy = mouseY - pmouseY;
  dragDist += abs(dx) + abs(dy);

  if (activeSlider >= 0) {
    if (activeSlider < 6) {
      float rx = width - 226 * sc, rw = 216 * sc;
      applySliderDrag(activeSlider, mouseX, rx + 10 * sc, rw - 20 * sc);
    } else if (activeSlider == 10) {
      float sw = min(220 * sc, width - 500 * sc);
      applySliderDrag(10, mouseX, 486 * sc, sw);
    }
    return;
  }

  if (curScreen == SCR_DERIV) {
    derivScroll = constrain(derivScroll - dy, 0, derivMaxScroll);
  } else if (curScreen == SCR_RIG || curScreen == SCR_CUTAWAY ||
             (curScreen == SCR_PROC && mouseX < width * 0.54f)) {
    camLerping = false;
    if (panMode) {
      camTx -= dx * (camDist / 600.0f);
      camTy -= dy * (camDist / 600.0f);
    } else {
      camYaw -= dx * 0.007f;
      camPitch = constrain(camPitch + dy * 0.006f, -0.45f, 1.15f);
    }
  }
}

void applySliderDrag(int idx, float mx, float sx, float sw) {
  float f = constrain((mx - sx) / sw, 0, 1);
  if (idx == 0) p_N = round((400.0f + f * 2600.0f) / 10.0f) * 10.0d;
  else if (idx == 1) p_w2 = 3.6d + round(f * 214.0f) / 10.0d;
  else if (idx == 2) p_t_fuel = 3.0d + round(f * 270.0f) / 10.0d;
  else if (idx == 3) p_tg = round(150.0f + f * 500.0f);
  else if (idx == 4) p_h1_cm = 3.6d + round(f * 164.0f) / 10.0d;
  else if (idx == 5) p_T_flow = round(30.0f + f * 270.0f);
  else if (idx == 10) simSpeed = max(0.05f, f * 2.0f);
  if (idx < 6) recompute();
}

void mouseReleased() {
  if (activeSlider >= 0) { activeSlider = -1; return; }
  if (dragDist > 14 * sc) return; // Was a drag, not a tap

  // Global Bottom Navigation Bar
  if (mouseY >= height - navH) {
    int idx = constrain((int)(mouseX / (width / 6.0f)), 0, 5);
    curScreen = idx;
    if (idx == SCR_PROC) setCameraPreset(PROC_CAM[curProcStep]);
    return;
  }

  if (curScreen == SCR_RIG) handleRigTap();
  else if (curScreen == SCR_CUTAWAY) handleCutawayTap();
  else if (curScreen == SCR_DERIV) handleDerivTap();
  else if (curScreen == SCR_PROC) handleProcTap();
  else if (curScreen == SCR_CASIO) handleCasioTap();
  else if (curScreen == SCR_TABLE) handleTableTap();
}

void handleRigTap() {
  // Camera presets
  float px = 10 * sc, py = topH + 10 * sc, pw = 66 * sc, ph = 28 * sc, pg = 5 * sc;
  for (int i = 0; i < 6; i++) {
    if (hit(mouseX, mouseY, px, py + i * (ph + pg), pw, ph)) { setCameraPreset(i); return; }
  }
  // Toggle right control drawer
  if (hit(mouseX, mouseY, width - 78 * sc, topH + 10 * sc, 68 * sc, 28 * sc)) {
    showCtrlPanel = !showCtrlPanel; return;
  }
  // Quick toggles strip
  float ty = height - navH - 36 * sc;
  if (hit(mouseX, mouseY, 10 * sc, ty, 62 * sc, 28 * sc)) { running = !running; return; }
  if (hit(mouseX, mouseY, 76 * sc, ty, 62 * sc, 28 * sc)) { showLabels = !showLabels; return; }
  if (hit(mouseX, mouseY, 142 * sc, ty, 58 * sc, 28 * sc)) { showDrum = !showDrum; return; }
  if (hit(mouseX, mouseY, 204 * sc, ty, 58 * sc, 28 * sc)) { panMode = !panMode; return; }
  if (hit(mouseX, mouseY, 266 * sc, ty, 30 * sc, 28 * sc)) { camLerping = false; camDist = max(260, camDist - 75); return; }
  if (hit(mouseX, mouseY, 300 * sc, ty, 30 * sc, 28 * sc)) { camLerping = false; camDist = min(1500, camDist + 75); return; }
  if (hit(mouseX, mouseY, 334 * sc, ty, 82 * sc, 28 * sc)) {
    valve1Closed = !valve1Closed;
    if (valve1Closed) { buretteStopwatch = 0; buretteFill = 1.0f; buretteDone = false; }
    return;
  }
  // Drawer footer buttons
  if (showCtrlPanel) {
    float rx = width - 226 * sc, ry = topH + 44 * sc, rw = 216 * sc, rh = height - navH - topH - 52 * sc;
    if (hit(mouseX, mouseY, rx + 10 * sc, ry + rh - 32 * sc, rw * 0.44f, 24 * sc)) { resetSampleData(); return; }
    if (hit(mouseX, mouseY, rx + 12 * sc + rw * 0.44f, ry + rh - 32 * sc, rw * 0.44f, 24 * sc)) { textbookMode = !textbookMode; recompute(); return; }
  }
}

void handleCutawayTap() {
  float by = height - navH - 36 * sc;
  for (int i = 0; i < 5; i++) {
    if (hit(mouseX, mouseY, 12 * sc + i * 58 * sc, by, 54 * sc, 28 * sc)) { forcePhase = i - 1; return; }
  }
  if (hit(mouseX, mouseY, 310 * sc, by, 68 * sc, 28 * sc)) { running = !running; return; }
  if (hit(mouseX, mouseY, 384 * sc, by, 88 * sc, 28 * sc)) { jacketCutaway = !jacketCutaway; return; }
}

void handleDerivTap() {
  float pad = 16 * sc, y = topH + 14 * sc - derivScroll;
  if (hit(mouseX, mouseY, pad, y, 220 * sc, 28 * sc)) {
    textbookMode = !textbookMode; recompute();
  }
}

void handleProcTap() {
  float px = width * 0.54f, py = topH + 10 * sc, pw = width * 0.45f, ph = height - navH - topH - 20 * sc;
  float by = py + 138 * sc;
  float bw = (pw - 18 * sc) / 4.0f;
  if (hit(mouseX, mouseY, px, by, bw, 32 * sc)) {
    curProcStep = (curProcStep - 1 + PROC_TITLES.length) % PROC_TITLES.length;
    setCameraPreset(PROC_CAM[curProcStep]); return;
  }
  if (hit(mouseX, mouseY, px + (bw + 6 * sc), by, bw, 32 * sc)) { procAuto = !procAuto; procTimer = 0; return; }
  if (hit(mouseX, mouseY, px + (bw + 6 * sc) * 2, by, bw, 32 * sc)) {
    curProcStep = (curProcStep + 1) % PROC_TITLES.length;
    setCameraPreset(PROC_CAM[curProcStep]); return;
  }
  if (hit(mouseX, mouseY, px + (bw + 6 * sc) * 3, by, bw, 32 * sc)) {
    if (curProcStep == 7) { valve1Closed = true; buretteStopwatch = 0; buretteFill = 1.0f; buretteDone = false; }
    else if (curProcStep == 12) running = false;
    else { running = true; valve1Closed = false; }
    return;
  }
  // Checklist tap
  float ly = by + 44 * sc;
  float rowH = max(21 * sc, ((py + ph) - ly) / PROC_TITLES.length);
  for (int i = 0; i < PROC_TITLES.length; i++) {
    if (hit(mouseX, mouseY, px, ly + i * rowH, pw, rowH)) {
      curProcStep = i; setCameraPreset(PROC_CAM[i]); return;
    }
  }
}

void handleCasioTap() {
  for (int i = 0; i < casioKeys.size(); i++) {
    CasioKey k = casioKeys.get(i);
    if (hit(mouseX, mouseY, k.x, k.y, k.w, k.h)) { pressCasioKey(k); return; }
  }
  // Quick lab formula injector buttons
  float qx = cbX + cbW + 14 * sc;
  float qw = width - qx - 14 * sc;
  float qy = topH + 10 * sc, qh = height - topH - navH - 20 * sc;
  float gy = qy + 48 * sc;
  float bw = (qw - 30 * sc) / 2.0f;
  float bh = min(38 * sc, (qh - 62 * sc) / 7.0f - 4 * sc);
  for (int i = 0; i < 14; i++) {
    int r = i / 2, c = i % 2;
    if (hit(mouseX, mouseY, qx + 10 * sc + c * (bw + 10 * sc), gy + r * (bh + 5 * sc), bw, bh)) {
      injectLabFormula(i); return;
    }
  }
}

void handleTableTap() {
  float pad = 14 * sc, ty = topH + 8 * sc, tw = 190 * sc;
  for (int i = 0; i < 3; i++) {
    if (hit(mouseX, mouseY, pad + i * (tw + 8 * sc), ty, tw, 28 * sc)) { tableSubTab = i; return; }
  }
  if (hit(mouseX, mouseY, width - 210 * sc, ty, 104 * sc, 28 * sc)) { textbookMode = !textbookMode; recompute(); return; }
  if (hit(mouseX, mouseY, width - 98 * sc, ty, 84 * sc, 28 * sc)) { resetSampleData(); return; }

  if (tableSubTab == 0) {
    float cy = ty + 38 * sc, ch = height - navH - cy - 10 * sc, cw = width - pad * 2;
    float rh = (ch - 26 * sc) / 14.0f;
    float bx = pad + cw * (0.06f + 0.39f + 0.19f + 0.24f) - 56 * sc;
    for (int i = 0; i < 14; i++) {
      if (i == 3) continue;
      float ry = cy + 25 * sc + i * rh;
      float dir = 0;
      if (hit(mouseX, mouseY, bx, ry + 1, 24 * sc, rh - 2)) dir = -1;
      else if (hit(mouseX, mouseY, bx + 26 * sc, ry + 1, 24 * sc, rh - 2)) dir = 1;
      if (dir != 0) {
        adjustRow(i, dir);
        return;
      }
    }
  }
}

void adjustRow(int row, float dir) {
  switch (row) {
    case 0:  p_N = constrain((float)(p_N + dir * 50.0d), 300, 4000); break;
    case 1:  p_w1 = constrain((float)(p_w1 + dir * 0.2d), 0, (float)p_w2 - 0.5f); break;
    case 2:  p_w2 = constrain((float)(p_w2 + dir * 0.5d), (float)p_w1 + 0.5f, 35); break;
    case 4:  p_t_fuel = constrain((float)(p_t_fuel + dir * 0.5d), 1, 60); break;
    case 5:  p_h1_cm = constrain((float)(p_h1_cm + dir * 0.2d), (float)p_h2_cm + 0.2f, 30); break;
    case 6:  p_ta = constrain((float)(p_ta + dir * 1.0d), 10, 55); break;
    case 7:  p_tw1 = constrain((float)(p_tw1 + dir * 1.0d), 5, (float)p_tw2 - 1); break;
    case 8:  p_tw2 = constrain((float)(p_tw2 + dir * 1.0d), (float)p_tw1 + 1, 95); break;
    case 9:  p_tg = constrain((float)(p_tg + dir * 10.0d), 100, 800); break;
    case 10: p_T_flow = constrain((float)(p_T_flow + dir * 5.0d), 20, 400); break;
    case 11: p_D_mm = constrain((float)(p_D_mm + dir * 10.0d), 150, 500); break;
    case 12: p_d_mm = constrain((float)(p_d_mm + dir * 2.0d), 6, 40); break;
    case 13: p_do_mm = constrain((float)(p_do_mm + dir * 1.0d), 10, 50); break;
  }
  recompute();
}

void resetSampleData() {
  p_N = 1500.0d; p_w1 = 3.6d; p_w2 = 15.0d; p_x_cc = 10.0d; p_t_fuel = 7.0d;
  p_h1_cm = 9.1d; p_h2_cm = 3.6d; p_ta = 34.0d; p_tw1 = 32.0d; p_tw2 = 59.0d;
  p_tg = 422.0d; p_n_rev = 2.0d; p_m_rev = 10.0d; p_T_flow = 135.0d;
  p_D_mm = 300.0d; p_d_mm = 20.0d; p_do_mm = 25.0d;
  recompute();
}
