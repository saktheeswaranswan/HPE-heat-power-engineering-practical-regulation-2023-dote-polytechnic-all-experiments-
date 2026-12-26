// ============================================================================
// MORSE TEST ON 4-CYLINDER 4-STROKE PETROL ENGINE - 3D SIMULATION (APDE / P3D)
// Compatible with APDE (Android Processing Development Environment) & Desktop
// No external libraries required!
//
// CONTROLS:
//   - Screen 1: Drag to rotate 3D engine | +/- to zoom | Tap CYL buttons
//   - Screen 2: Tap any table row or CYL button to inspect live calculation
//   - Screen 3: View all 7 complete model calculation steps at once
// ============================================================================

// --- Screen & Simulation State ---
int screenMode = 0;         // 0 = 3D Engine, 1 = Table & Live Calc, 2 = All 7 Steps
int cutCyl = 0;             // 0 = All 4 working, 1..4 = Cylinder 1..4 cut off
boolean useBookValues = false;
boolean paused = false;
int speedIdx = 1;           // 0 = 0.25x, 1 = 1.0x, 2 = 2.0x
float[] SPEED_VALS = {0.25, 1.0, 2.0};
String[] SPEED_LABELS = {"SLOW", "NORM", "FAST"};

float crankAngle = 0.0;     // Radians, cycles 0 .. 4*PI (720 deg 4-stroke)
float currentRPM = 1500.0;
float targetRPM = 1500.0;
float dipTimer = 0.0;
float loadAnimW = 9.5;
float rotorBobbin = 0.0;
float[] leverAngles = {0, 0, 0, 0};  // 0 = Closed (ON), PI*0.44 = Open (CUT OFF)

// --- 3D Camera (Orbit) ---
float camYaw = -0.34;
float camPitch = -0.18;
float camDist = 790.0;
boolean dragging = false;
float lastMouseX = 0, lastMouseY = 0;

// --- Constants from Observations & Sample Calculation (Pages 116-117) ---
final float D_MM = 300.0;
final float D_ROPE_MM = 20.0;
final float D_M = D_MM / 1000.0;           // 0.30 m
final float D_ROPE_M = D_ROPE_MM / 1000.0; // 0.02 m
final float RE_M = (D_M + D_ROPE_M) / 2.0; // 0.16 m
final float RATED_N = 1500.0;              // 1500 rpm
final float G_ACC = 9.81;

final String[] COND_NAMES = {
  "Four cylinders are working",
  "First cylinder is cut-off",
  "Second cylinder is cut-off",
  "Third cylinder is cut-off",
  "Fourth cylinder is cut-off"
};
final String[] SHORT_NAMES = {"ALL 4 ON", "CUT C1", "CUT C2", "CUT C3", "CUT C4"};

// Printed table values from Page 117 & Page 116
final float[] W1_BOOK = {1.50, 0.20, 2.25, 0.27, 0.26};
final float[] W2_BOOK = {10.00, 2.00, 3.00, 2.80, 3.20};
final float[] W_MODEL = {9.50, 2.80, 3.75, 3.53, 3.94};
final float[] BP_BOOK = {2.34, 0.69, 0.924, 0.87, 0.971};
final float[] IP_BOOK = {5.785, 1.62, 1.386, 1.44, 1.339};
final float ETA_BOOK = 40.44;

// Mathematically exact values computed from formula in setup()
float[] BP_EXACT = new float[5];
float[] IP_EXACT = new float[5]; // [0] = Total IP, [1..4] = IP1..IP4
float ETA_EXACT = 0.0;

// --- Engine Geometry & 4-Stroke Firing Order (1 - 3 - 4 - 2) ---
final float CYL_SPACING = 76.0;
float[] cylX = {-152, -76, 0, 76};
final float CRANK_Y = 82.0;     // Downward +Y in Processing
final float CRANK_R = 25.0;     // Stroke = 50
final float ROD_LEN = 82.0;     // Connecting rod length
final float CYL_R = 25.0;       // Cylinder bore radius
final float HEAD_Y = -62.0;     // Cylinder head underside
final float BLOCK_BOT_Y = 54.0; // Bottom of cylinder barrel
final float DRUM_X = 192.0;     // Flywheel / rope brake drum X center
final float DRUM_R = 58.0;      // Brake drum radius

// 4-stroke cycle phase offset for firing order 1 -> 3 -> 4 -> 2
// cyl 1: crank 0 | cyl 3: crank 180 | cyl 4: crank 360 | cyl 2: crank 540
final float[] CYL_PHASE = {0.0, PI, 3.0 * PI, 2.0 * PI};
// Distributor cap port angles (rotor moves at half crank speed: 0, 90, 180, 270 deg)
final float[] DIST_PORT_ANG = {0.0, 3.0 * HALF_PI, HALF_PI, PI};

// UI Button Registry (rebuilt every frame to stay synced with screen size)
ArrayList<RectBtn> btns = new ArrayList<RectBtn>();

class RectBtn {
  String id;
  float x, y, w, h;
  RectBtn(String id, float x, float y, float w, float h) {
    this.id = id;
    this.x = x;
    this.y = y;
    this.w = w;
    this.h = h;
  }
  boolean hit(float mx, float my) {
    return (mx >= x && mx <= x + w && my >= y && my <= y + h);
  }
}

void setup() {
  fullScreen(P3D);
  // Uncomment the line below ONLY in APDE on Android to lock landscape mode:
  // orientation(LANDSCAPE);
  computeModelValues();
  camDist = (width >= height) ? 740.0 : 1080.0;
}

void computeModelValues() {
  float factor = (2.0 * PI * RATED_N * RE_M * G_ACC) / 60000.0;
  for (int i = 0; i < 5; i++) {
    BP_EXACT[i] = factor * W_MODEL[i];
  }
  float sumIP = 0.0;
  for (int i = 1; i <= 4; i++) {
    IP_EXACT[i] = BP_EXACT[0] - BP_EXACT[i];
    sumIP += IP_EXACT[i];
  }
  IP_EXACT[0] = sumIP;
  ETA_EXACT = (BP_EXACT[0] / IP_EXACT[0]) * 100.0;
}

void draw() {
  updateSimulation();
  btns.clear();

  if (screenMode == 0) {
    draw3DEngineScreen();
  } else if (screenMode == 1) {
    drawTableAndCalcScreen();
  } else {
    drawAllStepsScreen();
  }
}

void updateSimulation() {
  // Smooth cutoff lever rotation (0 = closed/ON, PI*0.44 = open/CUT)
  for (int i = 0; i < 4; i++) {
    float goal = (cutCyl == i + 1) ? PI * 0.44 : 0.0;
    leverAngles[i] = lerp(leverAngles[i], goal, 0.16);
  }

  // Smooth dynamometer load animation
  loadAnimW = lerp(loadAnimW, W_MODEL[cutCyl], 0.08);

  // RPM dip and recovery when a cylinder is cut off (Morse test physics!)
  if (dipTimer > 0) {
    dipTimer -= 0.016;
    targetRPM = 1140.0 + (1.0 - constrain(dipTimer / 1.8, 0.0, 1.0)) * 360.0;
  } else {
    targetRPM = RATED_N;
  }
  currentRPM = lerp(currentRPM, targetRPM, 0.08);

  if (!paused) {
    float rpmRatio = currentRPM / RATED_N;
    crankAngle += 0.085 * SPEED_VALS[speedIdx] * rpmRatio;
    if (crankAngle >= TWO_PI * 2.0) {
      crankAngle -= TWO_PI * 2.0;
    }
    rotorBobbin = sin(frameCount * 0.09) * 4.0;
  }
}

void selectCondition(int cond) {
  if (cond != cutCyl && cond > 0) {
    dipTimer = 1.8; // Trigger realistic RPM drop & dynamometer recovery
  } else if (cond == 0) {
    dipTimer = 0.0;
  }
  cutCyl = cond;
}

// ============================================================================
// SCREEN 1: FULL 3D ENGINE, IGNITION CIRCUIT, CUTOFF LEVERS & DYNAMOMETER
// ============================================================================
void draw3DEngineScreen() {
  background(14, 21, 34);
  hint(ENABLE_DEPTH_TEST);

  // Setup 3D Perspective & Orbit Camera
  float aspect = (float)width / (float)height;
  perspective(PI / 3.0, aspect, 15.0, 5000.0);

  // Add subtle vibration shake while RPM is dipping on cylinder cutoff
  float shake = (dipTimer > 0.25 && !paused) ? (dipTimer * 1.4) : 0.0;
  float sx = random(-shake, shake);
  float sy = random(-shake, shake);

  float targetX = 12.0;
  float targetY = -12.0;
  float camX = targetX + camDist * cos(camPitch) * sin(camYaw);
  float camY = targetY + camDist * sin(camPitch);
  float camZ = camDist * cos(camPitch) * cos(camYaw);
  camera(camX + sx, camY + sy, camZ, targetX, targetY, 0, 0, 1, 0);

  // Studio Lighting
  ambientLight(95, 105, 125);
  directionalLight(230, 235, 250, -0.45, 0.75, -0.55);
  directionalLight(100, 145, 200, 0.6, -0.3, 0.6);
  pointLight(170, 210, 255, 0, -240, 240);

  // Draw 3D World
  drawFloorAndBench();
  drawEngineBackFrame();
  drawCrankshaftAndBearings();
  drawRopeBrakeDynamometer();
  drawWaterFlowMeter();
  drawPistonsRodsValves();
  drawIgnitionSystemAndLevers();
  drawCylinderGlassCutaways(); // Drawn LAST for clean transparency

  // Switch cleanly to 2D pixel-exact HUD overlay
  begin2D();
  drawEngineHUD();
}

void drawFloorAndBench() {
  // Grid floor at y = 212
  pushMatrix();
  translate(0, 212, 0);
  fill(20, 29, 44);
  noStroke();
  box(1300, 4, 900);
  stroke(42, 60, 88);
  strokeWeight(1);
  for (int x = -560; x <= 560; x += 80) {
    line(x, -3, -360, x, -3, 360);
  }
  for (int z = -360; z <= 360; z += 80) {
    line(-560, -3, z, 560, -3, z);
  }
  popMatrix();

  // Steel Test Bed Pedestal top at y = 152 (supports engine & dynamometer)
  noStroke();
  fill(46, 56, 72);
  pushMatrix();
  translate(22, 160, 0);
  box(580, 16, 175);
  popMatrix();

  // Pedestal legs down to floor y = 212
  fill(32, 40, 54);
  float[] legX = {-238, 282};
  float[] legZ = {-66, 66};
  for (int ix = 0; ix < 2; ix++) {
    for (int iz = 0; iz < 2; iz++) {
      pushMatrix();
      translate(legX[ix], 188, legZ[iz]);
      box(22, 48, 22);
      popMatrix();
    }
  }
}

void drawEngineBackFrame() {
  // Engine mounting feet & crank sump tray
  noStroke();
  fill(64, 76, 94);
  pushMatrix();
  translate(-38, 134, 0);
  box(340, 36, 92);
  popMatrix();

  // Rear solid crankcase wall (cutaway open on +Z front!)
  fill(74, 86, 106);
  pushMatrix();
  translate(-38, 92, -40);
  box(336, 78, 12);
  popMatrix();

  // Cylinder Head Block above cylinders (solid top rail with spark plug bosses)
  fill(112, 126, 145);
  pushMatrix();
  translate(-38, HEAD_Y - 12, -10);
  box(332, 22, 74);
  popMatrix();

  // Intake & Exhaust Manifold pipes along back (-Z)
  fill(96, 104, 118);
  pushMatrix();
  translate(-38, HEAD_Y + 4, -46);
  rotateZ(HALF_PI);
  drawCylinder(10, 320, 14);
  popMatrix();

  // Vertical water jacket walls between cylinders (solid back & sides)
  fill(84, 98, 120);
  for (int i = 0; i < 4; i++) {
    // Back cooling wall
    pushMatrix();
    translate(cylX[i], -4, -30);
    box(64, 116, 10);
    popMatrix();
    // Left divider rib
    pushMatrix();
    translate(cylX[i] - 32, -4, 0);
    box(8, 116, 56);
    popMatrix();
    if (i == 3) {
      pushMatrix();
      translate(cylX[i] + 32, -4, 0);
      box(8, 116, 56);
      popMatrix();
    }
  }
}

void drawCrankshaftAndBearings() {
  // Main bearing caps
  fill(95, 108, 124);
  for (int i = 0; i <= 4; i++) {
    float bx = -190 + i * CYL_SPACING;
    if (i == 4) bx = 114;
    pushMatrix();
    translate(bx, CRANK_Y, 0);
    box(10, 34, 44);
    popMatrix();
  }

  // Central shaft extending all the way right to flywheel/brake drum
  fill(190, 200, 212);
  noStroke();
  pushMatrix();
  translate(14, CRANK_Y, 0);
  rotateZ(HALF_PI);
  drawCylinder(7, 420, 14);
  popMatrix();

  // Individual crank throws (web plates + crankpin) synchronized with CYL_PHASE
  for (int i = 0; i < 4; i++) {
    float theta = crankAngle + CYL_PHASE[i];
    pushMatrix();
    translate(cylX[i], CRANK_Y, 0);
    rotateX(-theta); // verified: (0, -r, 0) maps to (-r*cos(t), +r*sin(t))

    // Left & right counterweight webs
    fill(120, 130, 146);
    pushMatrix();
    translate(-18, -CRANK_R * 0.45, 0);
    box(7, CRANK_R * 1.45, 20);
    popMatrix();
    pushMatrix();
    translate(18, -CRANK_R * 0.45, 0);
    box(7, CRANK_R * 1.45, 20);
    popMatrix();

    // Counterweight lobe opposite crankpin
    fill(88, 96, 112);
    pushMatrix();
    translate(0, 12, 0);
    box(42, 16, 26);
    popMatrix();

    // Crankpin journal
    fill(228, 232, 240);
    pushMatrix();
    translate(0, -CRANK_R, 0);
    rotateZ(HALF_PI);
    drawCylinder(7.5, 32, 12);
    popMatrix();

    popMatrix();
  }
}

void drawPistonsRodsValves() {
  for (int i = 0; i < 4; i++) {
    boolean isCut = (cutCyl == i + 1);
    float cyc = (crankAngle + CYL_PHASE[i]) % (TWO_PI * 2.0); // 0 .. 4*PI
    int stroke = int(cyc / PI); // 0=PWR, 1=EXH, 2=INT, 3=CMP

    // Crankpin position in Y-Z plane
    float pinY = CRANK_Y - CRANK_R * cos(cyc);
    float pinZ = CRANK_R * sin(cyc);

    // Exact slider-crank wrist pin Y (z = 0)
    float dyRod = sqrt(max(1.0, ROD_LEN * ROD_LEN - pinZ * pinZ));
    float wristY = pinY - dyRod;

    // Connecting rod midpoint & angle around X-axis
    float midY = (wristY + pinY) * 0.5;
    float midZ = pinZ * 0.5;
    float rodAng = atan2(pinZ, pinY - wristY);

    pushMatrix();
    translate(cylX[i], midY, midZ);
    rotateX(rodAng);
    noStroke();
    fill(175, 185, 200);
    box(11, ROD_LEN, 9);
    // Big end & small end collars
    fill(140, 152, 170);
    pushMatrix();
    translate(0, ROD_LEN * 0.5, 0);
    rotateZ(HALF_PI);
    drawCylinder(12, 15, 12);
    popMatrix();
    popMatrix();

    // Piston head & skirt
    pushMatrix();
    translate(cylX[i], wristY - 4, 0);
    noStroke();
    fill(isCut ? color(155, 165, 180) : color(220, 226, 236));
    drawCylinder(CYL_R - 2.5, 32, 20);
    // Two compression rings
    fill(55, 62, 74);
    pushMatrix();
    translate(0, -10, 0);
    drawCylinder(CYL_R - 1.8, 2.5, 20);
    popMatrix();
    pushMatrix();
    translate(0, -5, 0);
    drawCylinder(CYL_R - 1.8, 2.5, 20);
    popMatrix();
    // Wrist pin
    fill(90, 100, 114);
    rotateZ(HALF_PI);
    drawCylinder(5.5, 42, 12);
    popMatrix();

    // Intake Valve (left, blue) & Exhaust Valve (right, orange-red)
    float intLift = (stroke == 2) ? sin(cyc - TWO_PI) * 11.0 : 0.0;
    float exhLift = (stroke == 1) ? sin(cyc - PI) * 11.0 : 0.0;
    drawValve(cylX[i] - 12, HEAD_Y + intLift, color(56, 189, 248));
    drawValve(cylX[i] + 12, HEAD_Y + exhLift, color(251, 146, 60));

    // Spark Plug (SP1 .. SP4) centered in head
    float spTopY = HEAD_Y - 34;
    boolean sparkNow = (!isCut && (cyc < 0.36 || cyc > TWO_PI * 2.0 - 0.14));
    pushMatrix();
    translate(cylX[i], spTopY + 14, 0);
    noStroke();
    // Ceramic insulator
    fill(235, 240, 248);
    drawCylinder(4.2, 22, 10);
    // Hex metal nut
    fill(180, 188, 200);
    translate(0, 11, 0);
    drawCylinder(6.5, 7, 6);
    // Electrode tip inside cylinder
    fill(70, 76, 86);
    translate(0, 7, 0);
    drawCylinder(2.5, 9, 8);
    popMatrix();

    // Active Spark Flash
    if (sparkNow) {
      pushMatrix();
      translate(cylX[i], HEAD_Y + 9, 0);
      noStroke();
      fill(255, 255, 200, 245);
      sphere(7.5);
      fill(56, 220, 255, 160);
      sphere(12.5);
      popMatrix();
    }

    // Combustion / Intake / Exhaust Gas Volume inside Cylinder
    float chamberTop = HEAD_Y + 2;
    float crownY = wristY - 20;
    float chamberH = max(4.0, crownY - chamberTop);
    int gasCol = 0;
    if (isCut) {
      gasCol = color(75, 90, 112, 85); // Dead air (no combustion!)
    } else if (stroke == 0) { // POWER
      float fade = 1.0 - (cyc / PI);
      gasCol = color(255, int(90 + 145 * fade), 20, int(195 * fade + 40));
    } else if (stroke == 1) { // EXHAUST
      gasCol = color(120, 110, 105, 85);
    } else if (stroke == 2) { // INTAKE
      gasCol = color(40, 175, 245, 95);
    } else { // COMPRESSION
      float p = (cyc - 3.0 * PI) / PI;
      gasCol = color(int(60 + 120 * p), int(160 - 40 * p), 245, 115);
    }
    pushMatrix();
    translate(cylX[i], chamberTop + chamberH * 0.5, 0);
    noStroke();
    fill(gasCol);
    drawCylinder(CYL_R - 4.0, chamberH, 16);
    popMatrix();
  }
}

void drawValve(float vx, float vy, int col) {
  pushMatrix();
  translate(vx, vy, 0);
  noStroke();
  fill(col);
  // Valve stem extending into head
  pushMatrix();
  translate(0, -14, 0);
  drawCylinder(2.2, 28, 8);
  popMatrix();
  // Valve mushroom head
  drawCylinder(7.5, 3.0, 12);
  popMatrix();
}

void drawCylinderGlassCutaways() {
  // Draw semi-transparent front cutaway sleeves last for crisp visibility
  noStroke();
  for (int i = 0; i < 4; i++) {
    boolean isCut = (cutCyl == i + 1);
    pushMatrix();
    translate(cylX[i], -4, 0);
    fill(isCut ? color(248, 113, 113, 52) : color(135, 206, 250, 48));
    drawCylinder(CYL_R, 114, 22);
    popMatrix();
  }
}

void drawWaterFlowMeter() {
  // Water Flow Meter / Rotameter (from Page 113)
  pushMatrix();
  translate(-235, 20, -10);
  noStroke();
  // Top & bottom brass fittings
  fill(205, 165, 65);
  pushMatrix();
  translate(0, -48, 0);
  drawCylinder(12, 12, 12);
  popMatrix();
  pushMatrix();
  translate(0, 48, 0);
  drawCylinder(12, 12, 12);
  popMatrix();
  // Glass tube with cooling water
  fill(56, 189, 248, 95);
  drawCylinder(9, 86, 14);
  // Floating red bobbin indicator
  fill(244, 63, 94);
  pushMatrix();
  translate(0, -8 + rotorBobbin, 0);
  drawCylinder(6.5, 10, 12);
  popMatrix();
  popMatrix();

  // Blue cooling water pipes to engine block
  stroke(56, 189, 248);
  strokeWeight(5);
  line(-235, -28, -10, -184, -28, -30);
  line(-235, 68, -10, -184, 52, -30);
  strokeWeight(1);
}

void drawRopeBrakeDynamometer() {
  // Rotating Flywheel / Brake Drum at x = DRUM_X
  pushMatrix();
  translate(DRUM_X, CRANK_Y, 0);
  rotateX(-crankAngle);
  noStroke();

  // Outer drum cylinder
  fill(64, 72, 86);
  pushMatrix();
  rotateZ(HALF_PI);
  drawCylinder(DRUM_R, 34, 28);
  popMatrix();

  // Machined metallic rim band
  fill(175, 186, 202);
  pushMatrix();
  translate(14, 0, 0);
  rotateZ(HALF_PI);
  drawCylinder(DRUM_R - 7, 10, 24);
  popMatrix();

  // 4 rotating spokes so rotation is crystal clear
  fill(225, 120, 42);
  for (int s = 0; s < 4; s++) {
    pushMatrix();
    rotateX(s * HALF_PI);
    translate(17, 0, 0);
    box(6, DRUM_R * 1.72, 10);
    popMatrix();
  }
  popMatrix();

  // Rope wrapped around drum grooves (yellowish-tan hemp rope)
  noFill();
  stroke(226, 185, 106);
  strokeWeight(6);
  for (int k = 0; k < 2; k++) {
    float rx = DRUM_X - 7 + k * 14;
    beginShape();
    for (int a = 0; a <= 18; a++) {
      float ang = map(a, 0, 18, -HALF_PI, HALF_PI * 3.0);
      float ry = CRANK_Y + (DRUM_R + 3) * sin(ang);
      float rz = (DRUM_R + 3) * cos(ang);
      vertex(rx, ry, rz);
    }
    endShape();
  }

  // Dynamometer Steel Arch Support Frame
  noStroke();
  fill(78, 88, 104);
  pushMatrix();
  translate(DRUM_X, 42, -74);
  box(26, 224, 18);
  popMatrix();
  pushMatrix();
  translate(DRUM_X, -70, -40);
  box(34, 16, 86);
  popMatrix();

  // Screw Rod & Red Handwheel on top (loading arrangement)
  float screwShift = map(loadAnimW, 2.5, 10.0, 14, -8);
  fill(205, 212, 224);
  pushMatrix();
  translate(DRUM_X, -88 + screwShift * 0.4, -10);
  drawCylinder(5, 58, 10);
  popMatrix();
  fill(239, 68, 68);
  pushMatrix();
  translate(DRUM_X, -114 + screwShift * 0.4, -10);
  drawCylinder(22, 6, 16);
  popMatrix();

  // Spring Balance (W1) hanging above back tangent (-Z = -DRUM_R - 3)
  float sbY = -28 + screwShift * 0.3;
  stroke(226, 185, 106);
  strokeWeight(4);
  line(DRUM_X, sbY + 28, -61, DRUM_X, CRANK_Y, -61);
  line(DRUM_X, -62, -61, DRUM_X, sbY - 28, -61);
  noStroke();
  fill(235, 240, 245);
  pushMatrix();
  translate(DRUM_X, sbY, -61);
  box(26, 56, 16);
  popMatrix();
  // Red spring pointer moving with W1_BOOK[cutCyl]
  float ptrOff = map(W1_BOOK[cutCyl], 0.0, 2.5, -18, 18);
  fill(220, 38, 38);
  pushMatrix();
  translate(DRUM_X, sbY + ptrOff, -52);
  box(18, 5, 4);
  popMatrix();

  // Loading Device Weight Pan (W2) hanging off front tangent (+Z = +DRUM_R + 3)
  float panY = 124 + (10.0 - loadAnimW) * 1.6;
  stroke(226, 185, 106);
  strokeWeight(4);
  line(DRUM_X, CRANK_Y, 61, DRUM_X, panY, 61);
  noStroke();
  // Pan base
  fill(56, 66, 82);
  pushMatrix();
  translate(DRUM_X, panY + 6, 61);
  drawCylinder(26, 5, 16);
  popMatrix();
  // Stacked iron weight discs (scaled directly with W_MODEL[cutCyl])
  int discCount = max(1, round(map(W_MODEL[cutCyl], 2.5, 9.5, 1, 6)));
  for (int d = 0; d < discCount; d++) {
    fill(d % 2 == 0 ? color(40, 46, 58) : color(72, 82, 98));
    pushMatrix();
    translate(DRUM_X, panY - d * 7, 61);
    drawCylinder(20 - d * 0.6, 6, 14);
    popMatrix();
  }
  strokeWeight(1);
}

void drawIgnitionSystemAndLevers() {
  // 12V Battery (top-left, matching Page 108/110 schematics)
  pushMatrix();
  translate(-230, -148, -10);
  noStroke();
  fill(38, 46, 62);
  box(58, 42, 34);
  fill(220, 38, 38); // + terminal
  pushMatrix();
  translate(16, -24, 0);
  drawCylinder(4.5, 8, 10);
  popMatrix();
  fill(148, 163, 184); // - terminal
  pushMatrix();
  translate(-16, -24, 0);
  drawCylinder(4.5, 8, 10);
  popMatrix();
  popMatrix();

  // Ignition Switch
  pushMatrix();
  translate(-165, -172, -10);
  fill(250, 204, 21);
  drawCylinder(7, 10, 10);
  popMatrix();

  // Ignition Coil
  pushMatrix();
  translate(-98, -166, -10);
  fill(30, 64, 175);
  rotateZ(HALF_PI);
  drawCylinder(14, 42, 16);
  popMatrix();

  // Distributor (center-right top) with spinning rotor pointing to 1 -> 3 -> 4 -> 2
  float distX = 14, distY = -170, distZ = -4;
  pushMatrix();
  translate(distX, distY, distZ);
  noStroke();
  fill(62, 52, 46);
  drawCylinder(28, 22, 20);
  fill(185, 92, 48); // Distributor cap ring
  pushMatrix();
  translate(0, -12, 0);
  drawCylinder(26, 6, 20);
  popMatrix();

  // 4 Port Posts (1, 2, 3, 4)
  for (int i = 0; i < 4; i++) {
    float pa = DIST_PORT_ANG[i];
    float px = cos(pa) * 21;
    float pz = sin(pa) * 21;
    boolean portCut = (cutCyl == i + 1);
    float distAngle = (crankAngle * 0.5) % TWO_PI;
    float diff = abs(atan2(sin(distAngle - pa), cos(distAngle - pa)));
    boolean firingPort = (!portCut && diff < 0.28);
    fill(portCut ? color(239, 68, 68) : (firingPort ? color(255, 255, 130) : color(210, 175, 70)));
    pushMatrix();
    translate(px, -17, pz);
    drawCylinder(4.5, 9, 10);
    popMatrix();
  }

  // Spinning Rotor Arm
  pushMatrix();
  translate(0, -18, 0);
  rotateY(-crankAngle * 0.5);
  fill(250, 204, 21);
  translate(10, 0, 0);
  box(22, 5, 6);
  popMatrix();
  popMatrix();

  // Primary Low-Tension Wires (Battery -> Switch -> Coil -> Distributor)
  stroke(239, 68, 68);
  strokeWeight(3);
  line(-214, -172, -10, -165, -172, -10);
  line(-165, -172, -10, -119, -166, -10);
  stroke(250, 204, 21);
  line(-77, -166, -10, distX - 24, distY - 6, distZ);
  // Negative return wire to engine body
  stroke(100, 116, 139);
  line(-246, -172, -10, -258, -172, -10);
  line(-258, -172, -10, -258, 92, -10);
  line(-258, 92, -10, -206, 92, -10);

  // Support Rail for Cutoff Levers (matching Page 108/110)
  float leverY = -114;
  noStroke();
  fill(80, 92, 112);
  pushMatrix();
  translate(-38, leverY + 8, 8);
  box(320, 6, 10);
  popMatrix();

  // 4 High-Tension Wires + Cutoff Levers + Spark Plugs (SP1 .. SP4)
  for (int i = 0; i < 4; i++) {
    boolean isCut = (cutCyl == i + 1);
    float pa = DIST_PORT_ANG[i];
    float portX = distX + cos(pa) * 21;
    float portY = distY - 19;
    float portZ = distZ + sin(pa) * 21;

    // Upper HT wire: Distributor -> Cutoff Lever hinge
    stroke(isCut ? color(90, 98, 112) : color(56, 220, 255));
    strokeWeight(2.8);
    line(portX, portY, portZ, cylX[i], leverY, 8);

    // Cutoff Lever Switch (pivots UP in 3D when cut off!)
    pushMatrix();
    translate(cylX[i], leverY, 8);
    noStroke();
    fill(148, 163, 184);
    box(10, 10, 12);
    rotateZ(-leverAngles[i]);
    fill(isCut ? color(239, 68, 68) : color(34, 197, 94));
    translate(14, 0, 0);
    box(28, 5, 7);
    // Knob handle at lever tip
    fill(isCut ? color(255, 110, 110) : color(134, 239, 172));
    translate(14, -4, 0);
    sphere(5.5);
    popMatrix();

    // Lower HT wire: Cutoff Lever -> Spark Plug top
    float spTopY = HEAD_Y - 34;
    if (!isCut) {
      stroke(56, 220, 255);
      strokeWeight(2.8);
      line(cylX[i], leverY + 4, 8, cylX[i], spTopY, 0);

      // Animated electrical spark pulse traveling down the wire right before firing
      float cyc = (crankAngle + CYL_PHASE[i]) % (TWO_PI * 2.0);
      if (cyc > TWO_PI * 2.0 - 0.85 || cyc < 0.25) {
        float t = (cyc < 0.25) ? 1.0 : map(cyc, TWO_PI * 2.0 - 0.85, TWO_PI * 2.0, 0.0, 1.0);
        float px = lerp(cylX[i], cylX[i], t);
        float py = lerp(leverY + 4, spTopY, t);
        float pz = lerp(8, 0, t);
        pushMatrix();
        translate(px, py, pz);
        noStroke();
        fill(255, 255, 150);
        sphere(4.5);
        popMatrix();
      }
    } else {
      // Open broken circuit indicator
      stroke(239, 68, 68);
      strokeWeight(2.0);
      line(cylX[i], leverY + 18, 8, cylX[i], spTopY, 0);
    }
  }
  strokeWeight(1);
}

// ============================================================================
// 2D HUD OVERLAY ON SCREEN 1 (CONTROLS, TELEMETRY, CYLINDER BUTTONS)
// ============================================================================
void drawEngineHUD() {
  float s = constrain(min(width / 1000.0, height / 620.0), 0.72, 2.0);
  float pad = 12 * s;

  // Top Header Bar
  noStroke();
  fill(10, 16, 28, 220);
  rect(0, 0, width, 54 * s);
  stroke(48, 72, 108);
  line(0, 54 * s, width, 54 * s);

  textAlign(LEFT, CENTER);
  fill(56, 189, 248);
  textSize(16 * s);
  text("MORSE TEST - 4-CYLINDER PETROL ENGINE (3D)", pad, 20 * s);
  fill(190, 205, 225);
  textSize(11 * s);
  text("Condition: " + COND_NAMES[cutCyl] + "  |  Drag to rotate 3D view", pad, 39 * s);

  // Top-Right Navigation Button -> Screen 2 (Table & Model Calculation)
  float navW = 195 * s;
  float navH = 38 * s;
  drawBtn("GO_CALC", width - navW - pad, 8 * s, navW, navH,
          "NEXT: TABLE & CALC >>", color(14, 116, 144), color(6, 182, 212), true, color(255));

  // Left Compact Live Telemetry Card
  float cardW = 186 * s;
  float cardY = 64 * s;
  fill(10, 16, 28, 210);
  stroke(45, 68, 102);
  rect(pad, cardY, cardW, 134 * s, 8 * s);

  textAlign(LEFT, TOP);
  fill(250, 204, 21);
  textSize(12 * s);
  text("LIVE READINGS", pad + 10 * s, cardY + 8 * s);

  fill(230, 240, 250);
  textSize(11.5 * s);
  float bpVal = useBookValues ? BP_BOOK[cutCyl] : BP_EXACT[cutCyl];
  float ipVal = useBookValues ? IP_BOOK[cutCyl] : IP_EXACT[cutCyl];
  String ipLbl = (cutCyl == 0) ? "Total IP: " : ("IP" + cutCyl + ": ");
  String bpLbl = (cutCyl == 0) ? "BP: " : ("BP" + cutCyl + ": ");
  float etaVal = useBookValues ? ETA_BOOK : ETA_EXACT;

  text("Speed N : " + int(round(currentRPM)) + " rpm", pad + 10 * s, cardY + 29 * s);
  if (dipTimer > 0.15) {
    fill(248, 113, 113);
    text("Adjusting dyn. load...", pad + 10 * s, cardY + 46 * s);
  } else {
    fill(74, 222, 128);
    text("Rated speed restored", pad + 10 * s, cardY + 46 * s);
  }
  fill(226, 232, 240);
  text("Net W   : " + nf(W_MODEL[cutCyl], 1, 2) + " kg", pad + 10 * s, cardY + 64 * s);
  text(bpLbl + nf(bpVal, 1, 3) + " kW", pad + 10 * s, cardY + 81 * s);
  text(ipLbl + nf(ipVal, 1, 3) + " kW", pad + 10 * s, cardY + 98 * s);
  fill(56, 189, 248);
  text("Eff (eta): " + nf(etaVal, 1, 2) + " %", pad + 10 * s, cardY + 115 * s);

  // Right Compact Camera / Speed Controls
  float smW = 66 * s;
  float smH = 30 * s;
  float rx = width - pad - smW;
  drawBtn("PAUSE", rx, 64 * s, smW, smH, paused ? "PLAY" : "PAUSE",
          color(30, 41, 59), color(217, 119, 6), paused, color(255));
  drawBtn("SPEED", rx, 98 * s, smW, smH, SPEED_LABELS[speedIdx],
          color(30, 41, 59), color(59, 130, 246), true, color(255));
  drawBtn("ZOOM_IN", rx, 132 * s, smW * 0.48, smH, "+",
          color(30, 41, 59), color(71, 85, 105), false, color(255));
  drawBtn("ZOOM_OUT", rx + smW * 0.52, 132 * s, smW * 0.48, smH, "-",
          color(30, 41, 59), color(71, 85, 105), false, color(255));
  drawBtn("RESET_CAM", rx, 166 * s, smW, smH, "RESET",
          color(30, 41, 59), color(71, 85, 105), false, color(255));

  // Stroke Status Pills just above bottom bar (C1..C4 live stroke!)
  float barH = 58 * s;
  float pillY = height - barH - 36 * s;
  float pillW = (width - pad * 5) / 4.0;
  String[] strokeTxt = {"PWR", "EXH", "INT", "CMP"};
  int[] strokeCol = {
    color(234, 88, 12), color(100, 116, 139),
    color(14, 165, 233), color(99, 102, 241)
  };
  for (int i = 0; i < 4; i++) {
    boolean isCut = (cutCyl == i + 1);
    float cyc = (crankAngle + CYL_PHASE[i]) % (TWO_PI * 2.0);
    int st = int(cyc / PI);
    float px = pad + i * (pillW + pad);
    fill(isCut ? color(127, 29, 29, 230) : color(15, 23, 42, 220));
    stroke(isCut ? color(248, 113, 113) : strokeCol[st]);
    rect(px, pillY, pillW, 28 * s, 6 * s);
    textAlign(CENTER, CENTER);
    fill(isCut ? color(254, 202, 202) : color(241, 245, 249));
    textSize(11.5 * s);
    String txt = "CYL " + (i + 1) + " (SP" + (i + 1) + "): " + (isCut ? "CUT OFF" : strokeTxt[st]);
    text(txt, px + pillW * 0.5, pillY + 14 * s);
  }

  // Bottom Cylinder Cut-Off Switch Bar
  noStroke();
  fill(10, 16, 28, 235);
  rect(0, height - barH, width, barH);
  stroke(48, 72, 108);
  line(0, height - barH, width, height - barH);

  float bw = (width - pad * 6) / 5.0;
  float bh = barH - 14 * s;
  for (int i = 0; i < 5; i++) {
    int bg = (i == 0) ? color(22, 101, 52) : color(127, 29, 29);
    int act = (i == 0) ? color(34, 197, 94) : color(239, 68, 68);
    drawBtn("CYL_" + i, pad + i * (bw + pad), height - barH + 7 * s, bw, bh,
            SHORT_NAMES[i], bg, act, (cutCyl == i), color(255));
  }
}

// ============================================================================
// SCREEN 2: TABULAR COLUMN + OBSERVATIONS + LIVE MODEL CALCULATION
// ============================================================================
void drawTableAndCalcScreen() {
  begin2D();
  background(14, 21, 34);
  float s = constrain(min(width / 1000.0, height / 620.0), 0.72, 1.9);
  float pad = 12 * s;

  // Header
  noStroke();
  fill(10, 16, 28);
  rect(0, 0, width, 54 * s);
  stroke(48, 72, 108);
  line(0, 54 * s, width, 54 * s);

  drawBtn("GO_3D", pad, 8 * s, 140 * s, 38 * s,
          "<< 3D ENGINE", color(30, 64, 175), color(59, 130, 246), true, color(255));

  textAlign(CENTER, CENTER);
  fill(56, 189, 248);
  textSize(16 * s);
  text("TABULATION & MODEL CALCULATION", width * 0.5, 20 * s);
  fill(180, 195, 215);
  textSize(11 * s);
  text("Tap any table row or button below to update the live formula", width * 0.5, 39 * s);

  drawBtn("GO_STEPS", width - 160 * s - pad, 8 * s, 160 * s, 38 * s,
          "ALL 7 STEPS >>", color(14, 116, 144), color(6, 182, 212), true, color(255));

  // Observations Bar + Exact/Book Mode Toggle
  float obsY = 62 * s;
  float obsH = 34 * s;
  fill(20, 30, 48);
  stroke(45, 68, 102);
  rect(pad, obsY, width - pad * 2 - 155 * s, obsH, 6 * s);
  textAlign(LEFT, CENTER);
  fill(250, 204, 21);
  textSize(11.5 * s);
  text("Observations:   D = 300 mm = 0.30 m   |   d = 20 mm = 0.02 m   |   Re = (D+d)/2 = 0.16 m   |   N = 1500 rpm",
       pad + 10 * s, obsY + obsH * 0.5);

  drawBtn("TOGGLE_MODE", width - pad - 145 * s, obsY, 145 * s, obsH,
          useBookValues ? "MODE: BOOK PRINT" : "MODE: EXACT CALC",
          color(124, 58, 237), color(147, 51, 234), true, color(255));

  // Tabular Column (8 columns matching Pages 112 & 117)
  float tblY = obsY + obsH + 10 * s;
  float tblW = width - pad * 2;
  float hdrH = 44 * s;
  float rowH = 32 * s;

  // Proportional column widths summing to 1.0
  float[] cw = {0.06, 0.28, 0.09, 0.10, 0.10, 0.11, 0.13, 0.13};
  String[] headers = {
    "Sl.\nNo.", "Engine Condition", "Speed N\n(rpm)",
    "Spring W1\n(kg)", "Load W2\n(kg)", "Net W\n(kg)",
    "BP\n(kW)", "IP\n(kW)"
  };

  // Header row
  float cx = pad;
  for (int c = 0; c < 8; c++) {
    float w = cw[c] * tblW;
    fill(28, 44, 70);
    stroke(64, 92, 132);
    rect(cx, tblY, w, hdrH);
    fill(125, 211, 252);
    textAlign(CENTER, CENTER);
    textSize(11 * s);
    text(headers[c], cx + w * 0.5, tblY + hdrH * 0.5);
    cx += w;
  }

  // Data rows (clickable!)
  for (int r = 0; r < 5; r++) {
    float ry = tblY + hdrH + r * rowH;
    boolean active = (cutCyl == r);
    btns.add(new RectBtn("CYL_" + r, pad, ry, tblW, rowH));

    float bpShow = useBookValues ? BP_BOOK[r] : BP_EXACT[r];
    float ipShow = useBookValues ? IP_BOOK[r] : IP_EXACT[r];
    String ipTxt = (r == 0) ? ("IP=" + nf(ipShow, 1, 3)) : ("IP" + r + "=" + nf(ipShow, 1, 3));
    String bpTxt = (r == 0) ? ("BP=" + nf(bpShow, 1, 3)) : ("BP" + r + "=" + nf(bpShow, 1, 3));
    if (useBookValues && r == 0) bpTxt = "BP=2.34";

    String[] vals = {
      (r + 1) + ".", COND_NAMES[r], "1500",
      nf(W1_BOOK[r], 1, 2) + "*", nf(W2_BOOK[r], 1, 2) + "*",
      nf(W_MODEL[r], 1, 2), bpTxt, ipTxt
    };

    cx = pad;
    for (int c = 0; c < 8; c++) {
      float w = cw[c] * tblW;
      fill(active ? color(14, 116, 144, 215) : (r % 2 == 0 ? color(18, 28, 44) : color(22, 34, 52)));
      stroke(active ? color(56, 189, 248) : color(52, 72, 102));
      rect(cx, ry, w, rowH);

      fill(active ? color(255) : color(226, 232, 240));
      textSize(11 * s);
      if (c == 1) {
        textAlign(LEFT, CENTER);
        text(vals[c], cx + 8 * s, ry + rowH * 0.5);
      } else {
        textAlign(CENTER, CENTER);
        text(vals[c], cx + w * 0.5, ry + rowH * 0.5);
      }
      cx += w;
    }
  }

  // Footnote about printed textbook typos
  float noteY = tblY + hdrH + 5 * rowH + 6 * s;
  textAlign(LEFT, TOP);
  fill(251, 191, 36);
  textSize(9.8 * s);
  text("*Note: Textbook p.117 W1/W2 columns have misprints (W2-W1 != W); model calculation uses printed net load W = 9.5, 2.8, 3.75, 3.53, 3.94 kg. "
       + "Book p.116 subtracted IP from 2.31 instead of 2.34.", pad, noteY);

  // Live Model Calculation Card for Selected Cylinder Condition
  float barH = 56 * s;
  float calcY = noteY + 20 * s;
  float calcH = max(120 * s, height - barH - calcY - 8 * s);

  float leftW = tblW * 0.62;
  float rightW = tblW - leftW - pad;

  // Left card: Active Condition Step-by-Step Derivation
  fill(18, 28, 46);
  stroke(56, 189, 248);
  rect(pad, calcY, leftW, calcH, 8 * s);

  textAlign(LEFT, TOP);
  fill(56, 189, 248);
  textSize(13 * s);
  text("MODEL CALCULATION — " + COND_NAMES[cutCyl].toUpperCase(), pad + 12 * s, calcY + 10 * s);

  fill(236, 242, 248);
  textSize(11.8 * s);
  String bpSub = (cutCyl == 0) ? "BP" : ("BP" + cutCyl);
  String ipSub = (cutCyl == 0) ? "IP" : ("IP" + cutCyl);
  float ly = calcY + 34 * s;
  float gap = min(22 * s, (calcH - 42 * s) / 5.5);

  text("Formula :  " + bpSub + " = (2 x pi x N x W x Re x 9.81) / 60,000   kW", pad + 12 * s, ly);
  ly += gap;
  text("Subst.  :  " + bpSub + " = (2 x pi x 1500 x " + nf(W_MODEL[cutCyl], 1, 2) + " x 0.16 x 9.81) / 60,000", pad + 12 * s, ly);
  ly += gap;
  float bpAns = useBookValues ? BP_BOOK[cutCyl] : BP_EXACT[cutCyl];
  fill(74, 222, 128);
  text("Result  :  " + bpSub + " = " + nf(bpAns, 1, 3) + " kW", pad + 12 * s, ly);
  ly += gap * 1.15;

  fill(236, 242, 248);
  if (cutCyl == 0) {
    float ip1 = useBookValues ? IP_BOOK[1] : IP_EXACT[1];
    float ip2 = useBookValues ? IP_BOOK[2] : IP_EXACT[2];
    float ip3 = useBookValues ? IP_BOOK[3] : IP_EXACT[3];
    float ip4 = useBookValues ? IP_BOOK[4] : IP_EXACT[4];
    float tot = useBookValues ? IP_BOOK[0] : IP_EXACT[0];
    text("Total IP = IP1 + IP2 + IP3 + IP4", pad + 12 * s, ly);
    ly += gap;
    fill(250, 204, 21);
    text("= " + nf(ip1, 1, 3) + " + " + nf(ip2, 1, 3) + " + " + nf(ip3, 1, 3) + " + " + nf(ip4, 1, 3)
         + " = " + nf(tot, 1, 3) + " kW", pad + 12 * s, ly);
  } else {
    float bp0 = useBookValues ? BP_BOOK[0] : BP_EXACT[0];
    float ipN = useBookValues ? IP_BOOK[cutCyl] : IP_EXACT[cutCyl];
    text(ipSub + " = BP - " + bpSub + "  =  " + nf(bp0, 1, 3) + " - " + nf(bpAns, 1, 3) + " kW", pad + 12 * s, ly);
    ly += gap;
    fill(250, 204, 21);
    text("Result  :  " + ipSub + " = " + nf(ipN, 1, 3) + " kW"
         + (useBookValues ? "  (book printed; exact diff is " + nf(bp0 - bpAns, 1, 3) + ")" : ""),
         pad + 12 * s, ly);
  }

  // Right card: Engine Totals & Mechanical Efficiency
  float rx = pad + leftW + pad;
  fill(18, 28, 46);
  stroke(250, 204, 21);
  rect(rx, calcY, rightW, calcH, 8 * s);

  textAlign(LEFT, TOP);
  fill(250, 204, 21);
  textSize(12.5 * s);
  text("SUMMARY & EFFICIENCY", rx + 12 * s, calcY + 10 * s);

  float bpAll = useBookValues ? BP_BOOK[0] : BP_EXACT[0];
  float ipAll = useBookValues ? IP_BOOK[0] : IP_EXACT[0];
  float etaAll = useBookValues ? ETA_BOOK : ETA_EXACT;
  float ry2 = calcY + 34 * s;
  fill(230, 240, 250);
  textSize(11.3 * s);
  text("Total BP  = " + nf(bpAll, 1, 3) + " kW", rx + 12 * s, ry2); ry2 += gap;
  text("Total IP  = " + nf(ipAll, 1, 3) + " kW", rx + 12 * s, ry2); ry2 += gap;
  text("eta_m = (BP / IP) x 100", rx + 12 * s, ry2); ry2 += gap;
  text("= (" + nf(bpAll, 1, 3) + " / " + nf(ipAll, 1, 3) + ") x 100", rx + 12 * s, ry2); ry2 += gap * 1.1;
  fill(56, 220, 255);
  textSize(14 * s);
  text("eta_m = " + nf(etaAll, 1, 2) + " %", rx + 12 * s, ry2);

  // Bottom Cylinder Switch Bar (synced with Screen 1!)
  noStroke();
  fill(10, 16, 28);
  rect(0, height - barH, width, barH);
  stroke(48, 72, 108);
  line(0, height - barH, width, height - barH);

  float bw = (width - pad * 6) / 5.0;
  float bh = barH - 14 * s;
  for (int i = 0; i < 5; i++) {
    int bg = (i == 0) ? color(22, 101, 52) : color(127, 29, 29);
    int act = (i == 0) ? color(34, 197, 94) : color(239, 68, 68);
    drawBtn("CYL_" + i, pad + i * (bw + pad), height - barH + 7 * s, bw, bh,
            SHORT_NAMES[i], bg, act, (cutCyl == i), color(255));
  }
}

// ============================================================================
// SCREEN 3: ALL 7 COMPLETE MODEL CALCULATION STEPS (PAGES 114 & 116)
// ============================================================================
void drawAllStepsScreen() {
  begin2D();
  background(14, 21, 34);
  float s = constrain(min(width / 1000.0, height / 620.0), 0.72, 1.9);
  float pad = 12 * s;

  // Header
  noStroke();
  fill(10, 16, 28);
  rect(0, 0, width, 54 * s);
  stroke(48, 72, 108);
  line(0, 54 * s, width, 54 * s);

  drawBtn("GO_CALC", pad, 8 * s, 155 * s, 38 * s,
          "<< TABLE & CALC", color(30, 64, 175), color(59, 130, 246), true, color(255));
  textAlign(CENTER, CENTER);
  fill(56, 189, 248);
  textSize(15.5 * s);
  text("ALL 7 MODEL CALCULATION STEPS (" + (useBookValues ? "BOOK PRINTED" : "EXACT MATH") + ")", width * 0.5, 27 * s);
  drawBtn("TOGGLE_MODE", width - 145 * s - pad, 8 * s, 145 * s, 38 * s,
          useBookValues ? "MODE: BOOK" : "MODE: EXACT",
          color(124, 58, 237), color(147, 51, 234), true, color(255));

  float colW = (width - pad * 3) / 2.0;
  float topY = 66 * s;
  float cardH = (height - topY - pad * 5) / 4.0;

  float bp0 = useBookValues ? BP_BOOK[0] : BP_EXACT[0];

  // Steps 1 to 4 (Left column)
  for (int i = 0; i < 4; i++) {
    float cy = topY + i * (cardH + pad);
    fill(18, 28, 46);
    stroke(cutCyl == i ? color(56, 189, 248) : color(52, 72, 102));
    rect(pad, cy, colW, cardH, 7 * s);

    float bpV = useBookValues ? BP_BOOK[i] : BP_EXACT[i];
    textAlign(LEFT, TOP);
    fill(250, 204, 21);
    textSize(11.8 * s);
    text((i + 1) + ". " + COND_NAMES[i], pad + 10 * s, cy + 7 * s);

    fill(226, 232, 240);
    textSize(10.6 * s);
    String bLabel = (i == 0) ? "BP" : ("BP" + i);
    text(bLabel + " = (2*pi*1500*" + nf(W_MODEL[i], 1, 2) + "*0.16*9.81)/60000 = "
         + nf(bpV, 1, 3) + " kW", pad + 10 * s, cy + 28 * s);
    if (i > 0) {
      float ipV = useBookValues ? IP_BOOK[i] : IP_EXACT[i];
      fill(74, 222, 128);
      text("IP" + i + " = BP - " + bLabel + " = " + nf(bp0, 1, 3) + " - "
           + nf(bpV, 1, 3) + " = " + nf(ipV, 1, 3) + " kW", pad + 10 * s, cy + 48 * s);
    } else {
      fill(148, 163, 184);
      text("Observations: D=0.30 m, d=0.02 m, Re=0.16 m, N=1500 rpm", pad + 10 * s, cy + 48 * s);
    }
  }

  // Right Column: Step 5, Step 6, Step 7 + Result
  float rx = pad * 2 + colW;

  // Step 5 (4th cylinder cut off)
  float cy5 = topY;
  fill(18, 28, 46);
  stroke(cutCyl == 4 ? color(56, 189, 248) : color(52, 72, 102));
  rect(rx, cy5, colW, cardH, 7 * s);
  float bp4 = useBookValues ? BP_BOOK[4] : BP_EXACT[4];
  float ip4 = useBookValues ? IP_BOOK[4] : IP_EXACT[4];
  textAlign(LEFT, TOP);
  fill(250, 204, 21);
  textSize(11.8 * s);
  text("5. " + COND_NAMES[4], rx + 10 * s, cy5 + 7 * s);
  fill(226, 232, 240);
  textSize(10.6 * s);
  text("BP4 = (2*pi*1500*3.94*0.16*9.81)/60000 = " + nf(bp4, 1, 3) + " kW", rx + 10 * s, cy5 + 28 * s);
  fill(74, 222, 128);
  text("IP4 = BP - BP4 = " + nf(bp0, 1, 3) + " - " + nf(bp4, 1, 3) + " = " + nf(ip4, 1, 3) + " kW", rx + 10 * s, cy5 + 48 * s);

  // Step 6 (Total Indicated Power)
  float cy6 = topY + (cardH + pad);
  fill(18, 28, 46);
  stroke(52, 72, 102);
  rect(rx, cy6, colW, cardH, 7 * s);
  float ip1 = useBookValues ? IP_BOOK[1] : IP_EXACT[1];
  float ip2 = useBookValues ? IP_BOOK[2] : IP_EXACT[2];
  float ip3 = useBookValues ? IP_BOOK[3] : IP_EXACT[3];
  float ipTot = useBookValues ? IP_BOOK[0] : IP_EXACT[0];
  fill(250, 204, 21);
  textSize(11.8 * s);
  text("6. Indicated Power of the Engine (IP)", rx + 10 * s, cy6 + 7 * s);
  fill(226, 232, 240);
  textSize(10.6 * s);
  text("IP = IP1 + IP2 + IP3 + IP4 = " + nf(ip1, 1, 3) + " + " + nf(ip2, 1, 3) + " + "
       + nf(ip3, 1, 3) + " + " + nf(ip4, 1, 3), rx + 10 * s, cy6 + 28 * s);
  fill(56, 220, 255);
  textSize(12.2 * s);
  text("Total IP = " + nf(ipTot, 1, 3) + " kW", rx + 10 * s, cy6 + 48 * s);

  // Step 7 (Mechanical Efficiency)
  float cy7 = topY + 2 * (cardH + pad);
  fill(18, 28, 46);
  stroke(56, 189, 248);
  rect(rx, cy7, colW, cardH, 7 * s);
  float etaV = useBookValues ? ETA_BOOK : ETA_EXACT;
  fill(250, 204, 21);
  textSize(11.8 * s);
  text("7. Mechanical Efficiency (eta_m)", rx + 10 * s, cy7 + 7 * s);
  fill(226, 232, 240);
  textSize(10.6 * s);
  text("eta_m = (BP / IP) x 100 = (" + nf(bp0, 1, 3) + " / " + nf(ipTot, 1, 3) + ") x 100", rx + 10 * s, cy7 + 28 * s);
  fill(56, 220, 255);
  textSize(13 * s);
  text("Mechanical Efficiency eta_m = " + nf(etaV, 1, 2) + " %", rx + 10 * s, cy7 + 48 * s);

  // Result Card & Back to 3D button
  float cyR = topY + 3 * (cardH + pad);
  fill(16, 40, 36);
  stroke(34, 197, 94);
  rect(rx, cyR, colW, cardH, 7 * s);
  fill(74, 222, 128);
  textSize(11.8 * s);
  text("RESULT:", rx + 10 * s, cyR + 8 * s);
  fill(226, 232, 240);
  textSize(10.6 * s);
  text("Thus Morse test was conducted on the four cylinder petrol engine.\n"
       + "IP = " + nf(ipTot, 1, 3) + " kW,  eta_m = " + nf(etaV, 1, 2) + "%", rx + 10 * s, cyR + 28 * s);

  drawBtn("GO_3D", rx + colW - 135 * s, cyR + cardH - 36 * s, 125 * s, 28 * s,
          "<< BACK TO 3D", color(14, 116, 144), color(6, 182, 212), true, color(255));
}

// ============================================================================
// UTILITY FUNCTIONS (2D HUD SWITCH, BUTTONS, 3D CYLINDER, TOUCH/MOUSE INPUT)
// ============================================================================
void begin2D() {
  noLights();
  hint(DISABLE_DEPTH_TEST);
  perspective();
  camera();
  strokeWeight(1);
}

void drawBtn(String id, float x, float y, float w, float h, String label,
             int bgCol, int actCol, boolean active, int txtCol) {
  btns.add(new RectBtn(id, x, y, w, h));
  fill(active ? actCol : bgCol);
  stroke(active ? color(255, 255, 255, 220) : color(100, 116, 139, 170));
  strokeWeight(active ? 2 : 1);
  rect(x, y, w, h, 7);
  strokeWeight(1);
  fill(txtCol);
  textAlign(CENTER, CENTER);
  float fs = constrain(h * 0.34, 9.5, 16);
  textSize(fs);
  text(label, x + w * 0.5, y + h * 0.5);
}

// Self-contained Y-axis 3D cylinder (reliable across all APDE / Processing versions)
void drawCylinder(float r, float h, int seg) {
  float halfH = h * 0.5;
  beginShape(QUAD_STRIP);
  for (int i = 0; i <= seg; i++) {
    float a = TWO_PI * i / seg;
    float x = cos(a) * r;
    float z = sin(a) * r;
    vertex(x, -halfH, z);
    vertex(x, halfH, z);
  }
  endShape();

  // Top cap
  beginShape(TRIANGLE_FAN);
  vertex(0, -halfH, 0);
  for (int i = 0; i <= seg; i++) {
    float a = TWO_PI * i / seg;
    vertex(cos(a) * r, -halfH, sin(a) * r);
  }
  endShape();

  // Bottom cap
  beginShape(TRIANGLE_FAN);
  vertex(0, halfH, 0);
  for (int i = seg; i >= 0; i--) {
    float a = TWO_PI * i / seg;
    vertex(cos(a) * r, halfH, sin(a) * r);
  }
  endShape();
}

void mousePressed() {
  for (int i = btns.size() - 1; i >= 0; i--) {
    RectBtn b = btns.get(i);
    if (b.hit(mouseX, mouseY)) {
      handleButton(b.id);
      dragging = false;
      return;
    }
  }
  if (screenMode == 0) {
    dragging = true;
    lastMouseX = mouseX;
    lastMouseY = mouseY;
  }
}

void mouseDragged() {
  if (dragging && screenMode == 0) {
    camYaw += (mouseX - lastMouseX) * 0.008;
    camPitch = constrain(camPitch + (mouseY - lastMouseY) * 0.008, -1.15, 0.35);
    lastMouseX = mouseX;
    lastMouseY = mouseY;
  }
}

void mouseReleased() {
  dragging = false;
}

void handleButton(String id) {
  if (id.equals("GO_CALC")) {
    screenMode = 1;
  } else if (id.equals("GO_3D")) {
    screenMode = 0;
  } else if (id.equals("GO_STEPS")) {
    screenMode = 2;
  } else if (id.equals("TOGGLE_MODE")) {
    useBookValues = !useBookValues;
  } else if (id.equals("PAUSE")) {
    paused = !paused;
  } else if (id.equals("SPEED")) {
    speedIdx = (speedIdx + 1) % 3;
  } else if (id.equals("ZOOM_IN")) {
    camDist = max(380.0, camDist - 70.0);
  } else if (id.equals("ZOOM_OUT")) {
    camDist = min(1400.0, camDist + 70.0);
  } else if (id.equals("RESET_CAM")) {
    camYaw = -0.34;
    camPitch = -0.18;
    camDist = (width >= height) ? 740.0 : 1080.0;
  } else if (id.startsWith("CYL_")) {
    int c = int(id.substring(4));
    selectCondition(c);
  }
}
