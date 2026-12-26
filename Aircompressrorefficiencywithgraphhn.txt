/*
 * Test on Reciprocating Air Compressor (Volumetric Efficiency)
 * Complete Virtual Lab App for Android (APDE / Processing P3D)
 * Screens:
 * 1. Aim, Theory & Apparatus
 * 2. 3D Reciprocating Compressor Animation & Interactive Simulator
 * 3. Inputs & Observation Table (with Touch Numeric Keypad)
 * 4. Model Calculation & Full Tabulation
 * 5. Statistical Graph & Result
 */

// Constants & Physics Parameters
final float RHO_WATER = 1000.0; // kg/m^3
final float RHO_NTP = 1.293;    // kg/m^3
final float CD_ORIFICE = 0.64;  // Coefficient of discharge
final float G_ACC = 9.81;       // m/s^2

// Global UI & Screen State
int screen = 0;
final int NUM_SCREENS = 5;
float u = 1.0;
float vh = 800.0;
float mx = 0, my = 0;

PFont fontTitle, fontSub, fontBody, fontSmall, fontMono;

// Compressor Dimensions & Environmental Inputs
float D_mm = 100.0;   // Cylinder diameter (mm)
float L_mm = 100.0;   // Stroke length (mm)
float d0_mm = 10.0;   // Orifice diameter (mm)
float ta = 30.0;      // Ambient temperature (°C)
int acting = 1;       // 1 = Single acting, 2 = Double acting

// Observation Rows (Default 3 rows)
final int MAX_ROWS = 3;
float[] row_P  = {1.0, 2.0, 3.0};    // Delivery pressure (kg/cm^2)
float[] row_N  = {300, 300, 300};    // Speed (rpm)
float[] row_h1 = {25.0, 22.0, 19.0}; // Manometer reading h1 (cm)
float[] row_h2 = {5.0, 6.0, 7.0};    // Manometer reading h2 (cm)

// Calculated arrays
float[] calc_h    = new float[MAX_ROWS];
float[] calc_H    = new float[MAX_ROWS];
float[] calc_Va   = new float[MAX_ROWS];
float[] calc_Vact = new float[MAX_ROWS];
float[] calc_Vth  = new float[MAX_ROWS];
float[] calc_eta  = new float[MAX_ROWS];

// 3D Animation State
float crankAngle = 0;
float animN = 300;
float animP = 1.0;
float animH_cm = 20.0;
boolean animPaused = false;

// Slider Drag State
boolean draggingSpeed = false;
boolean draggingPress = false;
boolean draggingHead = false;

// Keypad / Editing State
String editingKey = "";
String editBuffer = "";
boolean showKeypad = false;

// Scroll offsets for text-heavy screens
float scrollY = 0;
float lastTouchY = 0;

// 3D Air Particles
ArrayList<PVector> particles = new ArrayList<PVector>();

void settings() {
  fullScreen(P3D);
}

void setup() {
  orientation(PORTRAIT);
  smooth(4);
  fontTitle = createFont("SansSerif", 28, true);
  fontSub   = createFont("SansSerif", 22, true);
  fontBody  = createFont("SansSerif", 18, true);
  fontSmall = createFont("SansSerif", 15, true);
  fontMono  = createFont("Monospaced", 16, true);

  initParticles();
  updateAllCalculations();
}

void initParticles() {
  particles.clear();
  for (int i = 0; i < 45; i++) {
    particles.add(new PVector(random(1), random(1), random(1)));
  }
}

// ============================================================================
// CORE CALCULATIONS (Based on Lab Manual Formulas)
// ============================================================================
void updateAllCalculations() {
  float D = D_mm / 1000.0;
  float L = L_mm / 1000.0;
  float d0 = d0_mm / 1000.0;
  float taSafe = max(ta, -270.0);

  // Density of air at RTP: rho_RTP = (rho_NTP * 273) / (273 + ta)
  float rho_RTP = (RHO_NTP * 273.0) / (273.0 + taSafe);

  // Cylinder area A = pi * D^2 / 4
  float A = PI * D * D / 4.0;

  // Orifice area a = pi * d0^2 / 4
  float a = PI * d0 * d0 / 4.0;

  for (int i = 0; i < MAX_ROWS; i++) {
    // Water manometer deflection h in m: h = |h1 - h2|
    float h_m = abs(row_h1[i] - row_h2[i]) / 100.0;
    calc_h[i] = h_m;

    // Air head H = h * (rho_w / rho_RTP)
    float H_m = h_m * (RHO_WATER / max(rho_RTP, 0.01));
    calc_H[i] = H_m;

    // Volume of air Va = Cd * a * sqrt(2 * g * H)
    float Va = CD_ORIFICE * a * sqrt(max(2.0 * G_ACC * H_m, 0.0));
    calc_Va[i] = Va;

    // Actual volume at NTP: Vact = (Va * 273) / (273 + ta)
    float Vact = (Va * 273.0) / (273.0 + taSafe);
    calc_Vact[i] = Vact;

    // Theoretical volume Vth = L * A * N / 60 (times 2 if double acting)
    float N = row_N[i];
    float Vth = acting * (L * A * N) / 60.0;
    calc_Vth[i] = Vth;

    // Volumetric efficiency eta_vol = (Vact / Vth) * 100
    float eta = (Vth > 0.0000001) ? (Vact / Vth) * 100.0 : 0.0;
    calc_eta[i] = eta;
  }

  // Sync animation sliders with Row 0
  animN = row_N[0];
  animP = row_P[0];
  animH_cm = abs(row_h1[0] - row_h2[0]);
}

// ============================================================================
// MAIN DRAW LOOP
// ============================================================================
void draw() {
  u = width / 480.0;
  vh = height / u;

  // Update 3D crank animation
  if (!animPaused && screen == 1) {
    float dTheta = map(animN, 50, 600, 0.015, 0.12);
    crankAngle += dTheta;
    if (crankAngle > TWO_PI) crankAngle -= TWO_PI;
  }

  background(18, 24, 38);

  // If on 3D screen, render 3D viewport first
  if (screen == 1) {
    draw3DScene();
  }

  // Render 2D UI Overlay
  setup2DCamera();
  scale(u);

  drawTopBar();

  switch (screen) {
    case 0: drawScreenConcept(); break;
    case 1: drawScreen3DUI(); break;
    case 2: drawScreenTable(); break;
    case 3: drawScreenModelCalc(); break;
    case 4: drawScreenGraph(); break;
  }

  drawBottomNav();

  if (showKeypad) {
    drawKeypadOverlay();
  }
}

void setup2DCamera() {
  noLights();
  hint(DISABLE_DEPTH_TEST);
  float fov = PI / 3.0;
  float cameraZ = (height / 2.0) / tan(fov / 2.0);
  perspective(fov, float(width) / float(height), cameraZ / 10.0, cameraZ * 10.0);
  camera(width / 2.0, height / 2.0, cameraZ, width / 2.0, height / 2.0, 0, 0, 1, 0);
}

// ============================================================================
// 3D RECIPROCATING AIR COMPRESSOR SCENE
// ============================================================================
void draw3DScene() {
  pushMatrix();
  hint(ENABLE_DEPTH_TEST);

  // Align 3D projection to screen pixels on z = 0 plane
  float fov = PI / 3.0;
  float cameraZ = (height / 2.0) / tan(fov / 2.0);
  perspective(fov, float(width) / float(height), cameraZ / 10.0, cameraZ * 10.0);
  camera(width * 0.5, height * 0.5, cameraZ,
         width * 0.5, height * 0.5, 0.0,
         0, 1, 0);

  // Lighting
  ambientLight(80, 90, 110);
  directionalLight(220, 230, 255, -0.4, 0.8, -0.6);
  directionalLight(120, 160, 210, 0.5, -0.3, -0.5);
  lightSpecular(255, 255, 255);

  pushMatrix();
  // Center compressor inside top 3D region (between banner y=94 and labels y=310)
  translate(width * 0.5, 188 * u, 0);
  scale(u * 0.62);
  rotateX(0.18);
  rotateY(-0.32);

  // Floor Grid / Base
  stroke(45, 65, 95);
  strokeWeight(1);
  for (int x = -300; x <= 300; x += 40) {
    line(x, 185, -110, x, 185, 110);
  }
  for (int z = -110; z <= 110; z += 40) {
    line(-300, 185, z, 300, 185, z);
  }

  float crankCY = 120.0;
  float R_crank = 34.0;
  float L_rod = 115.0;

  // 1. Electric Motor (Bottom Left of crankcase)
  pushMatrix();
  translate(-108, 125, 0);
  noStroke();
  fill(50, 110, 190);
  drawCylinder(34, 62);
  rotateZ(HALF_PI);
  fill(70, 140, 220);
  drawCylinder(28, 72);
  // Rotating fan blades on motor
  rotateX(crankAngle);
  fill(180, 210, 240);
  for (int i = 0; i < 4; i++) {
    rotateX(HALF_PI);
    box(10, 4, 48);
  }
  popMatrix();

  // Belt / Coupling Motor to Crank
  stroke(110, 115, 130);
  strokeWeight(6);
  line(-72, 112, 0, -40, 112, 0);
  line(-72, 128, 0, -40, 128, 0);
  strokeWeight(1);

  // 2. Crankcase & Flywheel
  float pinX = R_crank * sin(crankAngle);
  float pinY = -R_crank * cos(crankAngle);
  float worldPinY = crankCY + pinY;

  pushMatrix();
  translate(0, crankCY, 0);
  noStroke();
  fill(55, 65, 82);
  drawCylinder(62, 40);

  // Rotating Crank Disk (rotateZ(+crankAngle) keeps pin aligned with (pinX, pinY))
  pushMatrix();
  rotateZ(crankAngle);
  fill(85, 100, 125);
  drawCylinder(48, 14);
  translate(0, -R_crank, 12);
  fill(230, 180, 60);
  sphere(9);
  popMatrix();
  popMatrix();

  // 3. Cylinder & Reciprocating Piston (exact crank-slider kinematics)
  float wristY = crankCY - R_crank * cos(crankAngle) - sqrt(max(L_rod * L_rod - pinX * pinX, 1.0));

  // Connecting Rod (from Crank pin to Piston wrist pin)
  pushMatrix();
  translate(0, 0, 12);
  stroke(200, 210, 225);
  strokeWeight(8);
  line(pinX, worldPinY, 0, 0, wristY, 0);
  strokeWeight(1);
  popMatrix();

  // Cylinder Walls (Translucent)
  pushMatrix();
  translate(0, -12, 0);
  noFill();
  stroke(120, 210, 255, 175);
  strokeWeight(2.5);
  drawCylinder(48, 112);
  // Top Cylinder Head
  translate(0, -62, 0);
  fill(65, 80, 105, 235);
  stroke(150, 220, 255);
  strokeWeight(1.5);
  drawCylinder(54, 14);
  popMatrix();

  // Piston inside cylinder
  pushMatrix();
  translate(0, wristY - 12, 0);
  noStroke();
  fill(210, 220, 235);
  drawCylinder(42, 30);
  // Piston Rings
  stroke(60, 70, 90);
  strokeWeight(2.5);
  noFill();
  for (int r = -9; r <= 9; r += 9) {
    pushMatrix();
    translate(0, r, 0);
    drawCylinder(43, 2);
    popMatrix();
  }
  strokeWeight(1);
  popMatrix();

  // 4. Suction & Delivery Valves (Animated open/close)
  boolean isSuction = (sin(crankAngle) > 0);   // Piston moving down
  boolean isDelivery = (sin(crankAngle) <= 0); // Piston moving up

  // Suction Valve (Left top of cylinder head)
  pushMatrix();
  translate(-42, -88, 0);
  noStroke();
  fill(isSuction ? color(40, 230, 130) : color(180, 60, 60));
  box(18, 12, 22);
  popMatrix();

  // Delivery Valve (Right top of cylinder head)
  pushMatrix();
  translate(42, -88, 0);
  noStroke();
  fill(isDelivery ? color(255, 180, 40) : color(180, 60, 60));
  box(18, 12, 22);
  popMatrix();

  // 5. Left Air Tank with Orifice & Water Manometer
  pushMatrix();
  translate(-185, -20, 0);
  noStroke();
  fill(45, 75, 115);
  box(72, 72, 72);
  stroke(100, 180, 255);
  noFill();
  box(72, 72, 72);
  strokeWeight(1);

  // Orifice nozzle on Left face
  pushMatrix();
  translate(-42, 10, 0);
  rotateZ(HALF_PI);
  noStroke();
  fill(140, 210, 255);
  drawCylinder(11, 18);
  popMatrix();

  // Water Manometer U-Tube on top of Air Tank (shifted slightly left of pipe)
  pushMatrix();
  translate(-8, -36, 0);
  stroke(180, 220, 255, 210);
  strokeWeight(3.5);
  noFill();
  line(-14, -10, 0, -14, -60, 0);
  line(14, -10, 0, 14, -60, 0);
  arc(0, -10, 28, 20, 0, PI);

  // Water columns animated cleanly inside U-tube
  float halfDiff = map(constrain(animH_cm, 0, 35), 0, 35, 2, 20);
  float midWaterY = -32;
  stroke(50, 205, 255);
  strokeWeight(4.5);
  arc(0, -10, 28, 20, 0, PI);
  line(-14, -10, 0, -14, midWaterY - halfDiff, 0);
  line(14, -10, 0, 14, midWaterY + halfDiff, 0);
  strokeWeight(1);
  popMatrix();
  popMatrix(); // Close Air Tank transform BEFORE drawing world-space pipe

  // Pipe from Air Tank to Suction Valve
  stroke(90, 160, 220);
  strokeWeight(7);
  noFill();
  beginShape();
  vertex(-158, -56, 0);
  vertex(-158, -125, 0);
  vertex(-42, -125, 0);
  vertex(-42, -94, 0);
  endShape();
  strokeWeight(1);

  // 6. Right Air Storage / Receiver Tank
  pushMatrix();
  translate(190, -25, 0);
  noStroke();
  fill(58, 82, 120);
  drawCylinder(46, 104);
  // Top & Bottom rounded domes
  fill(75, 105, 150);
  pushMatrix();
  translate(0, -52, 0);
  scale(1, 0.35, 1);
  sphere(46);
  popMatrix();
  pushMatrix();
  translate(0, 52, 0);
  scale(1, 0.35, 1);
  sphere(46);
  popMatrix();

  // Pressure Gauge mounted on front face facing camera
  pushMatrix();
  translate(0, -28, 52);
  rotateX(HALF_PI);
  fill(235, 240, 245);
  noStroke();
  drawCylinder(24, 8);
  // Gauge Needle based on animP
  stroke(220, 50, 50);
  strokeWeight(3.5);
  float ang = map(constrain(animP, 0, 4), 0, 4, -PI * 0.75, PI * 0.75);
  line(0, 5.5, 0, 16 * sin(ang), 5.5, 16 * cos(ang));
  strokeWeight(1);
  popMatrix();

  // Flow Control Valve & Air Out nozzle
  pushMatrix();
  translate(54, -20, 0);
  noStroke();
  fill(160, 180, 205);
  rotateZ(HALF_PI);
  drawCylinder(7, 32);
  popMatrix();
  stroke(255, 100, 100);
  strokeWeight(4);
  line(54, -42, 0, 80, -42, 0);
  strokeWeight(1);
  popMatrix(); // Close Storage Tank transform BEFORE drawing world-space pipe

  // Pipe from Delivery Valve to Storage Tank
  stroke(90, 160, 220);
  strokeWeight(7);
  noFill();
  beginShape();
  vertex(42, -94, 0);
  vertex(42, -125, 0);
  vertex(190, -125, 0);
  vertex(190, -77, 0);
  endShape();
  strokeWeight(1);

  // 7. Animated Air Flow Particles
  noStroke();
  for (int i = 0; i < particles.size(); i++) {
    PVector pt = particles.get(i);
    float t = (pt.x + frameCount * 0.008 * map(animN, 100, 600, 0.4, 1.5)) % 1.0;
    float px, py, pz = pt.z * 12 - 6;
    if (i < 15) {
      // Atmospheric -> Orifice -> Air Tank
      px = map(t, 0, 1, -270, -215);
      py = -10;
      fill(120, 220, 255, 210);
    } else if (i < 30) {
      // Air Tank -> Suction Valve pipe
      px = map(t, 0, 1, -158, -42);
      py = -125;
      fill(70, 255, 160, 210);
    } else {
      // Delivery Valve -> Storage Tank pipe
      px = map(t, 0, 1, 42, 190);
      py = -125;
      fill(255, 200, 60, 210);
    }
    pushMatrix();
    translate(px, py, pz);
    sphere(4.5);
    popMatrix();
  }

  popMatrix();
  noLights();
  popMatrix();
}

// Helper to draw a 3D cylinder along Y axis
void drawCylinder(float r, float h) {
  int sides = 20;
  float halfH = h / 2.0;
  // Side faces
  beginShape(QUAD_STRIP);
  for (int i = 0; i <= sides; i++) {
    float a = TWO_PI * i / sides;
    float cx = r * cos(a);
    float cz = r * sin(a);
    vertex(cx, -halfH, cz);
    vertex(cx, halfH, cz);
  }
  endShape();

  // Top and bottom caps
  for (int cap = -1; cap <= 1; cap += 2) {
    float y = cap * halfH;
    beginShape(TRIANGLE_FAN);
    vertex(0, y, 0);
    for (int i = 0; i <= sides; i++) {
      float a = TWO_PI * i / sides;
      vertex(r * cos(a), y, r * sin(a));
    }
    endShape();
  }
}

// ============================================================================
// UI COMPONENTS (2D Overlay)
// ============================================================================
void drawTopBar() {
  noStroke();
  fill(12, 18, 30);
  rect(0, 0, 480, 52);

  String[] titles = {
    "1. Aim, Theory & Apparatus",
    "2. 3D Compressor Animation",
    "3. Observation & Data Table",
    "4. Model Calculation & Tabulation",
    "5. Graph & Statistical Result"
  };

  fill(90, 200, 255);
  textFont(fontSub, 19);
  textAlign(LEFT, CENTER);
  text(titles[screen], 16, 26);

  // Screen pill badge
  fill(35, 55, 85);
  rect(408, 12, 60, 28, 14);
  fill(180, 230, 255);
  textFont(fontSmall, 14);
  textAlign(CENTER, CENTER);
  text((screen + 1) + "/" + NUM_SCREENS, 438, 26);
}

void drawBottomNav() {
  noStroke();
  fill(12, 18, 30);
  rect(0, vh - 56, 480, 56);

  drawButton(12, vh - 46, 95, 36, "PREV", color(45, 70, 105), screen > 0);
  drawButton(192, vh - 46, 96, 36, "RESET", color(65, 60, 95), true);
  drawButton(373, vh - 46, 95, 36, "NEXT", color(30, 130, 190), screen < NUM_SCREENS - 1);
}

boolean drawButton(float x, float y, float w, float h, String label, color bg, boolean enabled) {
  boolean hover = (mx >= x && mx <= x + w && my >= y && my <= y + h);
  noStroke();
  if (!enabled) fill(40, 45, 55);
  else fill(hover ? lerpColor(bg, color(255), 0.22) : bg);
  rect(x, y, w, h, 8);

  fill(enabled ? color(235, 245, 255) : color(110, 120, 135));
  textFont(fontBody, 16);
  textAlign(CENTER, CENTER);
  text(label, x + w / 2, y + h / 2);
  return enabled && hover;
}

void drawPanel(float x, float y, float w, float h, color c) {
  noStroke();
  fill(c);
  rect(x, y, w, h, 10);
}

// ============================================================================
// SCREEN 0: AIM, THEORY & APPARATUS
// ============================================================================
void drawScreenConcept() {
  pushMatrix();
  translate(0, -scrollY);

  float y = 62;
  drawPanel(12, y, 456, 108, color(26, 38, 60));
  fill(110, 220, 255);
  textFont(fontSub, 20);
  textAlign(LEFT, TOP);
  text("Aim:", 24, y + 10);
  fill(230, 240, 255);
  textFont(fontBody, 15);
  textLeading(20);
  text("To conduct a test on given reciprocating air compressor and determine the volumetric efficiency at various delivery pressures.", 24, y + 38, 432, 62);

  y += 118;
  drawPanel(12, y, 456, 245, color(24, 34, 54));
  fill(110, 220, 255);
  textFont(fontSub, 20);
  text("Theory & Working Cycle:", 24, y + 10);
  fill(215, 228, 245);
  textFont(fontBody, 14);
  textLeading(18);
  String theory =
    "• A compressor sucks air at atmospheric pressure and increases its pressure by compressing it.\n" +
    "• Suction Stroke: During downward piston motion, cylinder pressure drops below atmospheric pressure; the inlet (suction) valve opens and air enters until BDC.\n" +
    "• Compression & Delivery: As the piston moves upwards, inlet valve closes and air is compressed until pressure exceeds delivery side pressure. The delivery valve opens and high-pressure air enters the storage tank until TDC.\n" +
    "• Clearance Volume: A small volume of high-pressure air remains in clearance at the end of delivery; it re-expands during the next downward stroke.\n" +
    "• Complete suction, compression, and delivery occur in one revolution of the crank.";
  text(theory, 24, y + 38, 432, 198);

  y += 255;
  drawPanel(12, y, 456, 135, color(26, 38, 60));
  fill(110, 220, 255);
  textFont(fontSub, 20);
  text("Requirements & Apparatus:", 24, y + 10);
  fill(220, 232, 248);
  textFont(fontBody, 14);
  textLeading(18);
  String req =
    "1. Reciprocating Air Compressor Test Rig (AC Motor driven)\n" +
    "2. Orifice Plate & Air Tank (Free Air Delivery measurement)\n" +
    "3. Water U-Tube Manometer (h1, h2 limb levels)\n" +
    "4. Tachometer (Speed N in rpm) & Thermometer (Ambient ta)\n" +
    "5. Pressure Gauge & Pressure Switch (Safety cut-off)";
  text(req, 24, y + 38, 432, 92);

  y += 145;
  drawPanel(12, y, 456, 165, color(24, 34, 54));
  fill(110, 220, 255);
  textFont(fontSub, 20);
  text("Key Governing Formulas:", 24, y + 10);
  fill(180, 240, 210);
  textFont(fontMono, 13);
  textLeading(17);
  String form =
    "rho_RTP = (rho_NTP * 273) / (273 + ta)\n" +
    "H = h * (rho_w / rho_RTP)   [Air head in m]\n" +
    "a = pi * d0^2 / 4           [Orifice area m^2]\n" +
    "Va = Cd * a * sqrt(2 * g * H),  Cd = 0.64\n" +
    "Vact = (Va * 273) / (273 + ta)\n" +
    "Vth = L * A * N / 60  (single/double acting)\n" +
    "eta_vol = (Vact / Vth) * 100 %";
  text(form, 24, y + 38, 432, 122);

  popMatrix();

  if (760 > vh - 56) {
    fill(120, 180, 230, 180);
    textFont(fontSmall, 13);
    textAlign(CENTER, BOTTOM);
    text("▲ Drag vertically to scroll ▼", 240, vh - 60);
  }
}

// ============================================================================
// SCREEN 1: 3D ANIMATION & INTERACTIVE CONTROLS
// ============================================================================
void drawScreen3DUI() {
  float top3DH = 340;

  // Stroke phase banner
  boolean isSuction = (sin(crankAngle) > 0);
  noStroke();
  fill(isSuction ? color(20, 110, 85, 220) : color(120, 85, 20, 220));
  rect(14, 62, 238, 32, 8);
  fill(255);
  textFont(fontBody, 14);
  textAlign(CENTER, CENTER);
  text(isSuction ? "SUCTION STROKE (Inlet Open)" : "COMPRESSION & DELIVERY", 133, 78);

  // Pause / Play button over 3D
  drawButton(362, 62, 104, 32, animPaused ? "PLAY" : "|| PAUSE", color(45, 75, 115), true);

  // 3D Labels below compressor
  fill(170, 220, 255);
  textFont(fontSmall, 13);
  textAlign(CENTER, TOP);
  text("Air Tank + Orifice", 88, 310);
  text("Crank + Electric Motor", 240, 320);
  text("Storage Tank + Gauge", 392, 310);

  // Control Panel below 3D
  float py = top3DH + 14;
  drawPanel(12, py, 456, 315, color(24, 34, 54));

  fill(110, 220, 255);
  textFont(fontSub, 19);
  textAlign(LEFT, TOP);
  text("Interactive Test Rig Parameters", 24, py + 10);

  // Slider 1: Speed N (rpm)
  float y1 = py + 46;
  fill(220, 230, 245);
  textFont(fontBody, 16);
  text("Compressor Speed (N): " + int(animN) + " rpm", 24, y1);
  drawSlider(24, y1 + 28, 432, 14, map(animN, 100, 600, 0, 1), color(60, 180, 255));

  // Slider 2: Delivery Pressure P (kg/cm^2)
  float y2 = y1 + 66;
  text("Delivery Pressure (P): " + nf(animP, 1, 2) + " kg/cm²", 24, y2);
  drawSlider(24, y2 + 28, 432, 14, map(animP, 0.5, 4.0, 0, 1), color(255, 170, 50));

  // Slider 3: Manometer Deflection h (cm)
  float y3 = y2 + 66;
  text("Manometer Deflection (h): " + nf(animH_cm, 1, 1) + " cm", 24, y3);
  drawSlider(24, y3 + 28, 432, 14, map(animH_cm, 2.0, 35.0, 0, 1), color(50, 220, 160));

  // Live Mini Readout
  float taSafe = max(ta, -270.0);
  float rho_RTP = (RHO_NTP * 273.0) / (273.0 + taSafe);
  float H_m = (animH_cm / 100.0) * (RHO_WATER / max(rho_RTP, 0.01));
  float a = PI * pow(d0_mm / 1000.0, 2) / 4.0;
  float Va = CD_ORIFICE * a * sqrt(max(2 * G_ACC * H_m, 0));
  float Vact = (Va * 273.0) / (273.0 + taSafe);
  float A = PI * pow(D_mm / 1000.0, 2) / 4.0;
  float Vth = acting * ((L_mm / 1000.0) * A * animN) / 60.0;
  float eta = (Vth > 0) ? (Vact / Vth) * 100.0 : 0;

  drawPanel(24, y3 + 54, 432, 74, color(16, 24, 40));
  fill(130, 240, 190);
  textFont(fontMono, 12.5);
  textAlign(LEFT, TOP);
  text("Air Head H  = " + nf(H_m, 1, 2) + " m", 34, y3 + 64);
  text("Vact = " + nf(Vact, 1, 6) + " m³/s  |  Vth = " + nf(Vth, 1, 6) + " m³/s", 34, y3 + 85);
  fill(255, 220, 90);
  textFont(fontMono, 13.5);
  text("Live Volumetric Efficiency η_vol = " + nf(eta, 1, 2) + " %", 34, y3 + 106);
}

void drawSlider(float x, float y, float w, float h, float val, color c) {
  val = constrain(val, 0, 1);
  noStroke();
  fill(45, 58, 80);
  rect(x, y, w, h, h / 2);
  fill(c);
  rect(x, y, w * val, h, h / 2);
  fill(255);
  ellipse(x + w * val, y + h / 2, h + 10, h + 10);
}

// ============================================================================
// SCREEN 2: INPUTS & OBSERVATION TABLE
// ============================================================================
void drawScreenTable() {
  float y = 62;

  // Apparatus Dimensions Card
  drawPanel(12, y, 456, 146, color(24, 34, 54));
  fill(110, 220, 255);
  textFont(fontSub, 19);
  textAlign(LEFT, TOP);
  text("Apparatus Dimensions (Tap to Edit)", 22, y + 8);

  float gx1 = 22, gx2 = 175, gx3 = 328;
  float gy1 = y + 40, gy2 = y + 72, gy3 = y + 104;

  drawParamChip(gx1, gy1, 140, 26, "D (mm):", D_mm, "D_mm");
  drawParamChip(gx2, gy1, 140, 26, "L (mm):", L_mm, "L_mm");
  drawParamChip(gx3, gy1, 132, 26, "d0 (mm):", d0_mm, "d0_mm");

  drawParamChip(gx1, gy2, 140, 26, "ta (°C):", ta, "ta");
  drawParamChip(gx2, gy2, 140, 26, "Acting:", acting, "acting");

  // Reset Defaults button inside card
  drawButton(gx3, gy2, 132, 26, "DEFAULTS", color(65, 95, 135), true);

  fill(180, 210, 240);
  textFont(fontSmall, 13);
  textAlign(LEFT, TOP);
  text("Cd = 0.64  |  rho_w = 1000 kg/m³  |  rho_NTP = 1.293 kg/m³", gx1, gy3 + 4);

  // Observation Table
  float ty = y + 156;
  fill(110, 220, 255);
  textFont(fontSub, 19);
  textAlign(LEFT, TOP);
  text("Observation Table (Tap value to edit)", 18, ty);
  ty += 28;

  // Table Header
  noStroke();
  fill(38, 56, 86);
  rect(12, ty, 456, 34, 6);
  fill(190, 230, 255);
  textFont(fontSmall, 12);
  textLeading(13);
  textAlign(CENTER, CENTER);
  text("SL", 28, ty + 17);
  text("P\n(kg/cm²)", 78, ty + 17);
  text("Speed N\n(rpm)", 142, ty + 17);
  text("h1\n(cm)", 207, ty + 17);
  text("h2\n(cm)", 265, ty + 17);
  text("h\n(m)", 318, ty + 17);
  text("H\n(m)", 368, ty + 17);
  text("η_vol\n(%)", 430, ty + 17);

  ty += 38;

  // Table Rows
  for (int i = 0; i < MAX_ROWS; i++) {
    color rowBg = (i % 2 == 0) ? color(22, 32, 52) : color(28, 40, 64);
    noStroke();
    fill(rowBg);
    rect(12, ty, 456, 42, 6);

    fill(255);
    textFont(fontBody, 15);
    textAlign(CENTER, CENTER);
    text(str(i + 1), 28, ty + 21);

    // Editable cells
    drawCellButton(50, ty + 5, 56, 32, nf(row_P[i], 1, 1));
    drawCellButton(114, ty + 5, 56, 32, str(int(row_N[i])));
    drawCellButton(180, ty + 5, 54, 32, nf(row_h1[i], 1, 1));
    drawCellButton(238, ty + 5, 54, 32, nf(row_h2[i], 1, 1));

    // Calculated cells
    fill(170, 235, 255);
    textFont(fontMono, 13);
    text(nf(calc_h[i], 1, 2), 318, ty + 21);
    text(nf(calc_H[i], 1, 1), 368, ty + 21);

    fill(130, 255, 180);
    text(nf(calc_eta[i], 1, 1) + "%", 430, ty + 21);

    ty += 48;
  }

  // Calculated intermediate summary below table
  float sy = ty + 12;
  drawPanel(12, sy, 456, 185, color(24, 34, 54));
  fill(110, 220, 255);
  textFont(fontSub, 19);
  textAlign(LEFT, TOP);
  text("Calculated Intermediate Values", 22, sy + 10);

  fill(220, 232, 248);
  textFont(fontMono, 13);
  textLeading(19);
  String summary = "";
  for (int i = 0; i < MAX_ROWS; i++) {
    summary += "Row " + (i + 1) + ": Va = " + nf(calc_Va[i], 1, 6) +
               "  Vact = " + nf(calc_Vact[i], 1, 6) +
               "\n       Vth = " + nf(calc_Vth[i], 1, 6) + " m³/s\n";
  }
  text(summary, 22, sy + 40, 436, 135);
}

void drawParamChip(float x, float y, float w, float h, String label, float val, String key) {
  noStroke();
  fill(40, 56, 84);
  rect(x, y, w, h, 6);
  fill(170, 210, 245);
  textFont(fontSmall, 13);
  textAlign(LEFT, CENTER);
  text(label, x + 8, y + h / 2);

  fill(255, 235, 130);
  textAlign(RIGHT, CENTER);
  String disp = key.equals("acting") ? str(int(val)) : nf(val, 1, 1);
  text(disp, x + w - 8, y + h / 2);
}

void drawCellButton(float x, float y, float w, float h, String val) {
  noStroke();
  fill(45, 68, 105);
  rect(x, y, w, h, 5);
  fill(255, 240, 150);
  textFont(fontBody, 15);
  textAlign(CENTER, CENTER);
  text(val, x + w / 2, y + h / 2);
}

// ============================================================================
// SCREEN 3: MODEL CALCULATION & FULL TABULATION
// ============================================================================
void drawScreenModelCalc() {
  pushMatrix();
  translate(0, -scrollY);

  float y = 62;
  drawPanel(12, y, 456, 325, color(24, 34, 54));
  fill(110, 220, 255);
  textFont(fontSub, 19);
  textAlign(LEFT, TOP);
  text("Model Calculation (Row 1 Step-by-Step)", 22, y + 10);

  float D = D_mm / 1000.0;
  float L = L_mm / 1000.0;
  float d0 = d0_mm / 1000.0;
  float taSafe = max(ta, -270.0);
  float rho_RTP = (RHO_NTP * 273.0) / (273.0 + taSafe);
  float A = PI * D * D / 4.0;
  float a = PI * d0 * d0 / 4.0;

  fill(200, 230, 255);
  textFont(fontMono, 12.5);
  textLeading(16.5);
  String modelStr =
    "Given:\n" +
    "  D = " + nf(D_mm, 1, 1) + " mm = " + nf(D, 1, 4) + " m\n" +
    "  L = " + nf(L_mm, 1, 1) + " mm = " + nf(L, 1, 4) + " m\n" +
    "  d0 = " + nf(d0_mm, 1, 1) + " mm = " + nf(d0, 1, 4) + " m, ta = " + nf(ta, 1, 1) + " °C\n" +
    "  P1 = " + nf(row_P[0], 1, 1) + " kg/cm², N1 = " + int(row_N[0]) + " rpm\n" +
    "  h1 = " + nf(row_h1[0], 1, 1) + " cm, h2 = " + nf(row_h2[0], 1, 1) + " cm\n\n" +
    "1. Cylinder Area A = pi*D²/4 = " + nf(A, 1, 6) + " m²\n" +
    "2. Orifice Area a = pi*d0²/4 = " + nf(a, 1, 8) + " m²\n" +
    "3. rho_RTP = (1.293*273)/(273+" + nf(ta, 1, 1) + ") = " + nf(rho_RTP, 1, 4) + " kg/m³\n" +
    "4. Deflection h = |h1-h2|/100 = " + nf(calc_h[0], 1, 3) + " m\n" +
    "5. Air Head H = h*(1000/rho_RTP) = " + nf(calc_H[0], 1, 2) + " m\n" +
    "6. Va = 0.64 * a * sqrt(2*9.81*H) = " + nf(calc_Va[0], 1, 6) + " m³/s\n" +
    "7. Vact = Va * 273 / (273+ta) = " + nf(calc_Vact[0], 1, 6) + " m³/s\n" +
    "8. Vth = " + (acting == 2 ? "2*" : "") + "L*A*N/60 = " + nf(calc_Vth[0], 1, 6) + " m³/s\n" +
    "9. eta_vol = (Vact/Vth)*100 = " + nf(calc_eta[0], 1, 2) + " %";
  text(modelStr, 22, y + 38, 436, 280);

  y += 335;
  // Full Tabulation Table
  drawPanel(12, y, 456, 236, color(20, 30, 48));
  fill(110, 220, 255);
  textFont(fontSub, 19);
  textAlign(LEFT, TOP);
  text("Final Tabulation", 22, y + 10);

  float ty = y + 40;
  noStroke();
  fill(40, 60, 92);
  rect(16, ty, 448, 36, 4);
  fill(200, 235, 255);
  textFont(fontSmall, 11.5);
  textLeading(13);
  textAlign(CENTER, CENTER);
  text("P\nkg/cm²", 42, ty + 18);
  text("N\nrpm", 86, ty + 18);
  text("h\nm", 130, ty + 18);
  text("H\nm", 176, ty + 18);
  text("Vact\nm³/s", 252, ty + 18);
  text("Vth\nm³/s", 338, ty + 18);
  text("η_vol\n%", 424, ty + 18);

  ty += 42;
  for (int i = 0; i < MAX_ROWS; i++) {
    noStroke();
    fill(i % 2 == 0 ? color(26, 38, 62) : color(32, 46, 74));
    rect(16, ty, 448, 42, 4);
    fill(255);
    textFont(fontMono, 12);
    text(nf(row_P[i], 1, 1), 42, ty + 21);
    text(str(int(row_N[i])), 86, ty + 21);
    text(nf(calc_h[i], 1, 2), 130, ty + 21);
    text(nf(calc_H[i], 1, 1), 176, ty + 21);
    text(nf(calc_Vact[i], 1, 6), 252, ty + 21);
    text(nf(calc_Vth[i], 1, 6), 338, ty + 21);
    fill(130, 255, 180);
    text(nf(calc_eta[i], 1, 2), 424, ty + 21);
    ty += 46;
  }

  y += 246;
  drawPanel(12, y, 456, 122, color(24, 36, 58));
  fill(110, 220, 255);
  textFont(fontSub, 19);
  textAlign(LEFT, TOP);
  text("Result & Procedure Summary:", 22, y + 10);
  fill(220, 232, 248);
  textFont(fontBody, 13.5);
  textLeading(18);
  text("• Procedure: Check oil & manometer water -> Close delivery valve -> Start motor -> Slowly open delivery valve to set desired pressure (1, 2, 3 kg/cm²) -> Record N, h1, h2 & ta.\n" +
       "• Result: Volumetric efficiency decreases as delivery pressure increases due to clearance volume re-expansion.", 22, y + 36, 436, 80);

  popMatrix();

  if (775 > vh - 56) {
    fill(120, 180, 230, 180);
    textFont(fontSmall, 13);
    textAlign(CENTER, BOTTOM);
    text("▲ Drag vertically to scroll ▼", 240, vh - 60);
  }
}

// ============================================================================
// SCREEN 4: STATISTICAL GRAPH & ANALYSIS
// ============================================================================
void drawScreenGraph() {
  float y = 62;
  drawPanel(12, y, 456, 360, color(22, 32, 52));
  fill(110, 220, 255);
  textFont(fontSub, 18);
  textAlign(LEFT, TOP);
  text("Graph: Delivery Pressure vs Volumetric Efficiency", 22, y + 10);

  // Plot Area
  float gx = 70, gy = y + 58, gw = 362, gh = 250;

  // Dynamic max pressure scale
  float maxP = 4.0;
  for (int i = 0; i < MAX_ROWS; i++) {
    if (row_P[i] > maxP) maxP = ceil(row_P[i]);
  }

  // Horizontal Grid & Y-axis labels (0% to 100%)
  for (int i = 0; i <= 5; i++) {
    float ly = gy + gh - (gh * i / 5.0);
    stroke(55, 80, 115);
    strokeWeight(1);
    line(gx, ly, gx + gw, ly);
    noStroke();
    fill(170, 210, 245);
    textFont(fontSmall, 12.5);
    textAlign(RIGHT, CENTER);
    text((i * 20) + "%", gx - 8, ly);
  }

  // Vertical Grid & X-axis labels
  int stepsX = max(4, int(maxP));
  for (int i = 0; i <= stepsX; i++) {
    float lx = gx + gw * (i / maxP);
    stroke(55, 80, 115);
    strokeWeight(1);
    line(lx, gy, lx, gy + gh);
    noStroke();
    fill(170, 210, 245);
    textFont(fontSmall, 12.5);
    textAlign(CENTER, TOP);
    text(str(i), lx, gy + gh + 6);
  }

  // Axis titles
  fill(120, 225, 255);
  textFont(fontBody, 15);
  textAlign(CENTER, TOP);
  text("Delivery Pressure P (kg/cm²)", gx + gw / 2, gy + gh + 28);
  pushMatrix();
  translate(24, gy + gh / 2);
  rotate(-HALF_PI);
  textAlign(CENTER, CENTER);
  text("Volumetric Efficiency η_vol (%)", 0, 0);
  popMatrix();

  // Sort indices by P so curve draws left-to-right even if rows are edited out of order
  int[] order = new int[MAX_ROWS];
  for (int i = 0; i < MAX_ROWS; i++) order[i] = i;
  for (int i = 0; i < MAX_ROWS - 1; i++) {
    for (int j = i + 1; j < MAX_ROWS; j++) {
      if (row_P[order[j]] < row_P[order[i]]) {
        int tmp = order[i];
        order[i] = order[j];
        order[j] = tmp;
      }
    }
  }

  // Plot bars & points
  noStroke();
  for (int i = 0; i < MAX_ROWS; i++) {
    float px = gx + gw * constrain(row_P[i] / maxP, 0, 1);
    float py = gy + gh - gh * constrain(calc_eta[i], 0, 100) / 100.0;

    // Bar
    fill(60, 160, 240, 90);
    float bw = 34;
    rect(px - bw / 2, py, bw, gy + gh - py, 4);

    // Point
    fill(255, 200, 60);
    ellipse(px, py, 12, 12);

    // Value callout
    fill(255);
    textFont(fontSmall, 12.5);
    textAlign(CENTER, BOTTOM);
    text(nf(calc_eta[i], 1, 1) + "%", px, py - 10);
  }

  // Connect points in sorted pressure order
  stroke(90, 255, 190);
  strokeWeight(3);
  noFill();
  beginShape();
  for (int k = 0; k < MAX_ROWS; k++) {
    int idx = order[k];
    float px = gx + gw * constrain(row_P[idx] / maxP, 0, 1);
    float py = gy + gh - gh * constrain(calc_eta[idx], 0, 100) / 100.0;
    vertex(px, py);
  }
  endShape();
  strokeWeight(1);

  // Statistical Summary Panel
  y += 372;
  drawPanel(12, y, 456, 155, color(24, 36, 58));
  fill(110, 220, 255);
  textFont(fontSub, 19);
  textAlign(LEFT, TOP);
  text("Statistical Analysis & Correlation", 22, y + 10);

  float meanEta = 0, maxEta = -1e9, minEta = 1e9;
  for (int i = 0; i < MAX_ROWS; i++) {
    meanEta += calc_eta[i];
    if (calc_eta[i] > maxEta) maxEta = calc_eta[i];
    if (calc_eta[i] < minEta) minEta = calc_eta[i];
  }
  meanEta /= MAX_ROWS;

  float variance = 0;
  for (int i = 0; i < MAX_ROWS; i++) {
    variance += pow(calc_eta[i] - meanEta, 2);
  }
  float stdDev = sqrt(variance / MAX_ROWS);

  fill(220, 235, 250);
  textFont(fontMono, 13);
  textLeading(19);
  String stats =
    "Mean Efficiency (μ)   = " + nf(meanEta, 1, 2) + " %\n" +
    "Maximum Efficiency    = " + nf(maxEta, 1, 2) + " %\n" +
    "Minimum Efficiency    = " + nf(minEta, 1, 2) + " %\n" +
    "Standard Deviation(σ) = " + nf(stdDev, 1, 2) + " %\n" +
    "Trend: Negative correlation between Pressure & η_vol";
  text(stats, 22, y + 38, 436, 110);

  // Conclusion
  y += 164;
  drawPanel(12, y, 456, 66, color(18, 42, 46));
  fill(120, 255, 200);
  textFont(fontBody, 14.5);
  textLeading(19);
  textAlign(LEFT, CENTER);
  text("Result: Thus, the volumetric efficiency of the reciprocating air compressor is determined at various delivery pressures.", 22, y + 33, 436, 56);
}

// ============================================================================
// BUILT-IN TOUCH NUMERIC KEYPAD OVERLAY
// ============================================================================
void drawKeypadOverlay() {
  noStroke();
  fill(0, 0, 0, 170);
  rect(0, 0, 480, vh);

  float kw = 320, kh = 360;
  float kx = (480 - kw) / 2.0;
  float ky = (vh - kh) / 2.0;

  fill(26, 38, 62);
  rect(kx, ky, kw, kh, 14);

  fill(120, 225, 255);
  textFont(fontBody, 16);
  textAlign(LEFT, CENTER);
  text("Edit: " + editingKey, kx + 18, ky + 26);

  fill(16, 24, 40);
  rect(kx + 18, ky + 46, kw - 36, 40, 6);
  fill(255, 240, 130);
  textFont(fontTitle, 24);
  textAlign(RIGHT, CENTER);
  text(editBuffer + "_", kx + kw - 28, ky + 66);

  String[] keys = {
    "1", "2", "3",
    "4", "5", "6",
    "7", "8", "9",
    ".", "0", "DEL"
  };

  float bw = 88, bh = 44, gap = 8;
  float startX = kx + 18, startY = ky + 98;

  for (int i = 0; i < keys.length; i++) {
    int col = i % 3;
    int row = i / 3;
    float bx = startX + col * (bw + gap);
    float by = startY + row * (bh + gap);
    boolean hover = (mx >= bx && mx <= bx + bw && my >= by && my <= by + bh);

    fill(hover ? color(75, 115, 170) : color(42, 62, 96));
    rect(bx, by, bw, bh, 8);
    fill(255);
    textFont(fontSub, 19);
    textAlign(CENTER, CENTER);
    text(keys[i], bx + bw / 2, by + bh / 2);
  }

  // OK & Cancel buttons
  drawButton(kx + 18, ky + kh - 54, 140, 40, "CANCEL", color(110, 50, 55), true);
  drawButton(kx + 166, ky + kh - 54, 136, 40, "OK", color(35, 150, 95), true);
}

// ============================================================================
// TOUCH / MOUSE INTERACTION
// ============================================================================
void mousePressed() {
  mx = mouseX / u;
  my = mouseY / u;
  lastTouchY = my;

  if (screen == 1 && !showKeypad) {
    float top3DH = 340;
    float py = top3DH + 14;
    float y1 = py + 46;
    float y2 = y1 + 66;
    float y3 = y2 + 66;

    if (mx >= 24 && mx <= 456) {
      if (my >= y1 + 14 && my <= y1 + 52) draggingSpeed = true;
      if (my >= y2 + 14 && my <= y2 + 52) draggingPress = true;
      if (my >= y3 + 14 && my <= y3 + 52) draggingHead = true;
    }
  }

  handleClick(mx, my);
}

void mouseDragged() {
  mx = mouseX / u;
  my = mouseY / u;

  if (screen == 1 && !showKeypad) {
    if (draggingSpeed) {
      float val = constrain((mx - 24) / 432.0, 0, 1);
      animN = map(val, 0, 1, 100, 600);
      row_N[0] = animN;
      updateAllCalculations();
    } else if (draggingPress) {
      float val = constrain((mx - 24) / 432.0, 0, 1);
      animP = map(val, 0, 1, 0.5, 4.0);
      row_P[0] = animP;
      updateAllCalculations();
    } else if (draggingHead) {
      float val = constrain((mx - 24) / 432.0, 0, 1);
      animH_cm = map(val, 0, 1, 2.0, 35.0);
      row_h1[0] = animH_cm + row_h2[0];
      updateAllCalculations();
    }
  } else if ((screen == 0 || screen == 3) && !showKeypad && my > 52 && my < vh - 56) {
    float dy = my - lastTouchY;
    float contentH = (screen == 0) ? 760 : 775;
    float maxScroll = max(0, contentH - (vh - 56));
    scrollY = constrain(scrollY - dy, 0, maxScroll);
    lastTouchY = my;
  }
}

void mouseReleased() {
  draggingSpeed = false;
  draggingPress = false;
  draggingHead = false;
}

void handleClick(float cx, float cy) {
  if (showKeypad) {
    handleKeypadClick(cx, cy);
    return;
  }

  // Bottom Nav Bar
  if (cy >= vh - 56) {
    if (cx >= 12 && cx <= 107 && screen > 0) {
      screen--;
      scrollY = 0;
    } else if (cx >= 192 && cx <= 288) {
      row_P  = new float[]{1.0, 2.0, 3.0};
      row_N  = new float[]{300, 300, 300};
      row_h1 = new float[]{25.0, 22.0, 19.0};
      row_h2 = new float[]{5.0, 6.0, 7.0};
      D_mm = 100; L_mm = 100; d0_mm = 10; ta = 30; acting = 1;
      updateAllCalculations();
    } else if (cx >= 373 && cx <= 468 && screen < NUM_SCREENS - 1) {
      screen++;
      scrollY = 0;
    }
    return;
  }

  // Screen 1: Pause / Play
  if (screen == 1) {
    if (cx >= 362 && cx <= 466 && cy >= 62 && cy <= 94) {
      animPaused = !animPaused;
    }
  }

  // Screen 2: Editable Cells & Defaults
  if (screen == 2) {
    float y = 62 + 156 + 28 + 38; // Start of observation rows

    // Defaults button
    if (cx >= 328 && cx <= 460 && cy >= 62 + 72 && cy <= 62 + 98) {
      D_mm = 100; L_mm = 100; d0_mm = 10; ta = 30; acting = 1;
      updateAllCalculations();
      return;
    }

    for (int i = 0; i < MAX_ROWS; i++) {
      float ry = y + i * 48;
      if (cy >= ry + 5 && cy <= ry + 37) {
        if (cx >= 50 && cx <= 106)  openKeypad("P_" + i);
        if (cx >= 114 && cx <= 170) openKeypad("N_" + i);
        if (cx >= 180 && cx <= 234) openKeypad("h1_" + i);
        if (cx >= 238 && cx <= 292) openKeypad("h2_" + i);
      }
    }

    // Apparatus chips
    float ay = 62;
    if (cy >= ay + 40 && cy <= ay + 66) {
      if (cx >= 22 && cx <= 162)  openKeypad("D_mm");
      if (cx >= 175 && cx <= 315) openKeypad("L_mm");
      if (cx >= 328 && cx <= 460) openKeypad("d0_mm");
    }
    if (cy >= ay + 72 && cy <= ay + 98) {
      if (cx >= 22 && cx <= 162)  openKeypad("ta");
      if (cx >= 175 && cx <= 315) openKeypad("acting");
    }
  }
}

void openKeypad(String key) {
  editingKey = key;
  editBuffer = "";
  showKeypad = true;
}

void handleKeypadClick(float cx, float cy) {
  float kw = 320, kh = 360;
  float kx = (480 - kw) / 2.0;
  float ky = (vh - kh) / 2.0;

  // Cancel
  if (cx >= kx + 18 && cx <= kx + 158 && cy >= ky + kh - 54 && cy <= ky + kh - 14) {
    showKeypad = false;
    return;
  }
  // OK
  if (cx >= kx + 166 && cx <= kx + 302 && cy >= ky + kh - 54 && cy <= ky + kh - 14) {
    applyEditedValue();
    showKeypad = false;
    return;
  }

  String[] keys = {"1", "2", "3", "4", "5", "6", "7", "8", "9", ".", "0", "DEL"};
  float bw = 88, bh = 44, gap = 8;
  float startX = kx + 18, startY = ky + 98;

  for (int i = 0; i < keys.length; i++) {
    int col = i % 3;
    int row = i / 3;
    float bx = startX + col * (bw + gap);
    float by = startY + row * (bh + gap);
    if (cx >= bx && cx <= bx + bw && cy >= by && cy <= by + bh) {
      if (keys[i].equals("DEL")) {
        if (editBuffer.length() > 0) {
          editBuffer = editBuffer.substring(0, editBuffer.length() - 1);
        }
      } else if (keys[i].equals(".")) {
        if (editBuffer.indexOf('.') < 0 && editBuffer.length() < 8) {
          editBuffer += ".";
        }
      } else {
        if (editBuffer.length() < 8) editBuffer += keys[i];
      }
      return;
    }
  }
}

void applyEditedValue() {
  if (editBuffer.length() == 0 || editBuffer.equals(".")) return;
  float val = float(editBuffer);
  if (Float.isNaN(val) || Float.isInfinite(val)) return;

  if (editingKey.equals("D_mm")) D_mm = max(val, 10);
  else if (editingKey.equals("L_mm")) L_mm = max(val, 10);
  else if (editingKey.equals("d0_mm")) d0_mm = max(val, 1);
  else if (editingKey.equals("ta")) ta = val;
  else if (editingKey.equals("acting")) acting = (int(val) == 2) ? 2 : 1;
  else {
    int idx = int(editingKey.substring(editingKey.length() - 1));
    idx = constrain(idx, 0, MAX_ROWS - 1);
    if (editingKey.startsWith("P_")) row_P[idx] = max(val, 0.1);
    else if (editingKey.startsWith("N_")) row_N[idx] = max(val, 10);
    else if (editingKey.startsWith("h1_")) row_h1[idx] = val;
    else if (editingKey.startsWith("h2_")) row_h2[idx] = val;
  }
  updateAllCalculations();
}
