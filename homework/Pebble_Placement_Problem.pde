// =====================================================
// [Homework 5] Pebble Placement Problem (Dynamic Programming)
// -----------------------------------------------------
// 3 x n 판의 각 칸에 정수가 있을 때 조약돌을 놓아 합을 최대로 한다.
//  - 가로 또는 세로로 이웃한 두 칸에 함께 놓을 수 없다
//  - 모든 열에 조약돌이 하나 이상 있어야 한다
//
// 한 열의 배치를 비트마스크로 표현 (1행 = 1, 2행 = 2, 3행 = 4)
//  세로로 붙지 않는 0이 아닌 마스크 → 1(1행), 2(2행), 4(3행), 5(1행+3행)
//  옆 열에 올 수 있는 조건 → (a & b) == 0  (같은 행을 쓰지 않음)
//
// 점화식  S[c][k] = W(c, k) + max{ S[c-1][j] : 패턴 j와 k가 양립 }
//         답 = max{ S[n][k] }
//
// 조작법
//  SPACE : 다음 열 계산        BACKSPACE : 한 열 되돌리기
//  ENTER : 끝까지 계산         0 : 처음부터
//  판 클릭 : 내 조약돌 놓기/빼기 (직접 풀어 보고 최적값과 비교)
//  X : 내 조약돌 모두 지우기    V : 완전 탐색으로 정답 검증
//  R : 랜덤 판                 [ / ] : 열 수 줄이기 / 늘리기
// =====================================================

int[][] board = {
  {  9, -3, 14,  6, -7, 11,  4,  8 },
  {  5, 12, -2, 10, 13,  2, 15, -4 },
  { -6,  8, 10,  3,  9, -5,  7, 12 }
};
int cols;

IntList patterns = new IntList();   // 가능한 패턴 (비트마스크)
int[][] score;      // score[c][k] : c열을 패턴 k로 놓았을 때 최대 합
int[][] back;       // back[c][k]  : 그때 직전 열에서 고른 패턴 번호
int[] path;         // 최적 배치에서 열마다 고른 패턴 번호
int bestTotal;
int shownCols = 0;  // 화면에 계산 결과를 보여준 열 수

boolean[][] mine;   // 사용자가 직접 놓은 조약돌
String verifyMsg = "";
int bfBest;
long bfCount;

float left = 160, span, cw;
int boardY = 95, cellH = 50;
int tableY = 300, rowH = 40;
PFont font;

void setup() {
  size(1000, 720);
  font = createFont("Malgun Gothic", 32);   // 맥: "AppleSDGothicNeo-Regular"
  textFont(font);

  // 세로로 붙은 행이 없는 패턴만 자동으로 고르기
  for (int m = 1; m < 8; m++)
    if ((m & (m >> 1)) == 0) patterns.append(m);

  cols = board[0].length;
  solve();
}

// =====================================================
// 패턴 관련 함수
// =====================================================
boolean uses(int mask, int r) {
  return ((mask >> r) & 1) == 1;
}

boolean fits(int a, int b) {
  return (patterns.get(a) & patterns.get(b)) == 0;
}

int weight(int c, int k) {
  int s = 0;
  for (int r = 0; r < 3; r++)
    if (uses(patterns.get(k), r)) s += board[r][c];
  return s;
}

String patternName(int k) {
  String s = "";
  for (int r = 0; r < 3; r++) {
    if (uses(patterns.get(k), r)) s += (s.length() > 0 ? "·" : "") + (r + 1);
  }
  return s + "행";
}

// =====================================================
// DP (bottom-up)
// =====================================================
void solve() {
  int P = patterns.size();
  score = new int[cols][P];
  back = new int[cols][P];

  for (int k = 0; k < P; k++) {
    score[0][k] = weight(0, k);
    back[0][k] = -1;
  }

  for (int c = 1; c < cols; c++) {
    for (int k = 0; k < P; k++) {
      int pick = -1;
      for (int j = 0; j < P; j++) {
        if (fits(j, k) && (pick < 0 || score[c - 1][j] > score[c - 1][pick])) pick = j;
      }
      back[c][k] = pick;
      score[c][k] = weight(c, k) + score[c - 1][pick];
    }
  }

  // 마지막 열에서 가장 큰 값 → 뒤로 따라가며 배치 복원
  int end = 0;
  for (int k = 1; k < P; k++)
    if (score[cols - 1][k] > score[cols - 1][end]) end = k;
  bestTotal = score[cols - 1][end];

  path = new int[cols];
  for (int c = cols - 1; c >= 0; c--) {
    path[c] = end;
    end = back[c][end];
  }

  mine = new boolean[3][cols];
  shownCols = 0;
  verifyMsg = "";
  println("최적 합 = " + bestTotal + "   배치 = " + pathText());
}

String pathText() {
  String s = "";
  for (int c = 0; c < cols; c++) s += (c > 0 ? ", " : "") + patternName(path[c]);
  return "[" + s + "]";
}

// 완전 탐색으로 검증 (모든 유효 배치를 다 따져 봄)
void verify() {
  bfBest = Integer.MIN_VALUE;
  bfCount = 0;
  explore(0, -1, 0);
  verifyMsg = "완전 탐색: 가능한 배치 " + bfCount + "가지 중 최댓값 " + bfBest
            + (bfBest == bestTotal ? "  →  DP 결과와 일치" : "  →  DP 결과와 다름!");
  println(verifyMsg);
}

void explore(int c, int prev, int sum) {
  if (c == cols) {
    bfCount++;
    if (sum > bfBest) bfBest = sum;
    return;
  }
  for (int k = 0; k < patterns.size(); k++)
    if (prev < 0 || fits(prev, k)) explore(c + 1, k, sum + weight(c, k));
}

// =====================================================
// 사용자 배치 점검
// =====================================================
boolean conflict(int r, int c) {
  if (!mine[r][c]) return false;
  return (r > 0 && mine[r - 1][c]) || (r < 2 && mine[r + 1][c])
      || (c > 0 && mine[r][c - 1]) || (c < cols - 1 && mine[r][c + 1]);
}

boolean emptyCol(int c) {
  return !mine[0][c] && !mine[1][c] && !mine[2][c];
}

boolean anyMine() {
  for (int r = 0; r < 3; r++)
    for (int c = 0; c < cols; c++)
      if (mine[r][c]) return true;
  return false;
}

String myStatus() {
  if (!anyMine()) return "판을 클릭해서 직접 조약돌을 놓아 보세요.";
  int sum = 0, bad = 0, empty = 0;
  for (int c = 0; c < cols; c++) {
    if (emptyCol(c)) empty++;
    for (int r = 0; r < 3; r++) {
      if (mine[r][c]) sum += board[r][c];
      if (conflict(r, c)) bad++;
    }
  }
  if (bad > 0 || empty > 0)
    return "내 배치: 합 " + sum + "  (규칙 위반 — 이웃한 돌 " + bad + "개, 빈 열 " + empty + "개)";
  return "내 배치: 합 " + sum + "  /  최적 " + bestTotal + (sum == bestTotal ? "  → 최적 배치를 찾았어요!" : "");
}

// =====================================================
// 그리기
// =====================================================
float colX(int c) {
  return left + c * span;
}

void draw() {
  background(250);
  span = (width - left - 30) / (float) cols;
  cw = span * 0.74;

  textAlign(LEFT, BASELINE);
  fill(20);
  textSize(20);
  text("[Homework 5] Pebble Placement Problem  (3 x " + cols + ")", 20, 32);
  fill(110);
  textSize(13);
  text("이웃한 두 칸(가로·세로)에 함께 놓을 수 없고, 모든 열에 돌이 하나 이상 있어야 합니다.", 20, 54);

  drawBoard();
  drawTable();
  drawInfo();
}

void drawBoard() {
  boolean finished = (shownCols == cols);
  boolean any = anyMine();

  textAlign(CENTER, CENTER);
  textSize(13);
  for (int c = 0; c < cols; c++) {
    fill(any && emptyCol(c) ? color(220, 60, 40) : color(90));
    text((c + 1) + "열", colX(c) + cw / 2, boardY - 14);
  }
  fill(90);
  for (int r = 0; r < 3; r++) text((r + 1) + "행", left - 28, boardY + r * cellH + cellH / 2);

  for (int r = 0; r < 3; r++) {
    for (int c = 0; c < cols; c++) {
      float x = colX(c), y = boardY + r * cellH;

      stroke(150);
      strokeWeight(1);
      if (!finished && c == shownCols - 1) fill(255, 245, 200);
      else fill(255);
      rect(x, y, cw, cellH - 4, 4);

      float d = min(cw, cellH) * 0.72;
      // 최적 배치 (계산이 끝나면 표시)
      if (finished && uses(patterns.get(path[c]), r)) {
        noStroke();
        fill(255, 175, 70);
        ellipse(x + cw / 2, y + (cellH - 4) / 2, d, d);
      }
      // 내가 놓은 돌 (파란 테두리, 규칙 위반이면 빨강)
      if (mine[r][c]) {
        noFill();
        stroke(conflict(r, c) ? color(220, 50, 40) : color(40, 100, 220));
        strokeWeight(4);
        ellipse(x + cw / 2, y + (cellH - 4) / 2, d + 8, d + 8);
      }

      fill(0);
      textSize(18);
      text(board[r][c], x + cw / 2, y + (cellH - 4) / 2);
    }
  }
}

void drawPatternIcon(int k, float x, float y, float h) {
  float s = h / 3;
  for (int r = 0; r < 3; r++) {
    stroke(120);
    strokeWeight(1);
    fill(uses(patterns.get(k), r) ? color(255, 175, 70) : color(255));
    rect(x, y + r * s, s, s);
  }
}

void drawTable() {
  int P = patterns.size();
  boolean finished = (shownCols == cols);

  textAlign(LEFT, BASELINE);
  fill(0);
  textSize(15);
  text("DP 표   S[c][k] = c열을 패턴 k로 놓았을 때 1~c열의 최대 합   (화살표 = 고른 직전 패턴)", 20, tableY - 16);

  // 화살표 먼저 (칸 사이 빈 공간에 그려짐)
  for (int c = 1; c < shownCols; c++) {
    for (int k = 0; k < P; k++) {
      int j = back[c][k];
      boolean onPath = finished && path[c] == k && path[c - 1] == j;
      float x1 = colX(c - 1) + cw, y1 = tableY + j * rowH + rowH / 2;
      float x2 = colX(c),          y2 = tableY + k * rowH + rowH / 2;
      stroke(onPath ? color(240, 130, 30) : color(175));
      strokeWeight(onPath ? 3 : 1.2);
      line(x1, y1, x2, y2);
      float a = atan2(y2 - y1, x2 - x1);
      line(x2, y2, x2 - 7 * cos(a - 0.45), y2 - 7 * sin(a - 0.45));
      line(x2, y2, x2 - 7 * cos(a + 0.45), y2 - 7 * sin(a + 0.45));
    }
  }

  for (int k = 0; k < P; k++) {
    float y = tableY + k * rowH;
    drawPatternIcon(k, 24, y + 5, rowH - 10);
    textAlign(LEFT, CENTER);
    textSize(14);
    fill(50);
    text("패턴 " + patternName(k), 46, y + rowH / 2);

    for (int c = 0; c < cols; c++) {
      float x = colX(c);
      boolean known = c < shownCols;

      if (finished && path[c] == k) fill(255, 200, 130);
      else if (!finished && c == shownCols - 1) fill(255, 240, 180);
      else if (known) fill(255);
      else fill(236);
      stroke(165);
      strokeWeight(1);
      rect(x, y + 2, cw, rowH - 4, 4);

      if (known) {
        fill(0);
        textAlign(CENTER, CENTER);
        textSize(16);
        text(score[c][k], x + cw / 2, y + rowH / 2);
      }
    }
  }
}

void drawInfo() {
  int P = patterns.size();
  float y0 = tableY + P * rowH + 20;
  fill(255);
  stroke(205);
  strokeWeight(1);
  rect(20, y0, width - 40, height - y0 - 10, 8);

  float tx = 38;
  textAlign(LEFT, CENTER);

  if (shownCols == 0) {
    fill(120);
    textSize(15);
    text("SPACE를 누르면 1열부터 한 열씩 DP 값을 계산합니다.  (ENTER: 끝까지)", tx, y0 + 22);
  } else {
    int c = shownCols - 1;
    fill(30, 100, 200);
    textSize(15);
    text((c + 1) + "열 계산", tx, y0 + 20);
    textSize(13);
    fill(40);
    for (int k = 0; k < P; k++) {
      String line = "S[" + (c + 1) + "][" + patternName(k) + "] = W " + weight(c, k);
      if (c > 0) {
        String cand = "";
        for (int j = 0; j < P; j++)
          if (fits(j, k)) cand += (cand.length() > 0 ? ", " : "") + patternName(j) + " " + score[c - 1][j];
        line += " + max{ " + cand + " } = " + weight(c, k) + " + " + score[c - 1][back[c][k]];
      }
      line += " = " + score[c][k];
      text(line, tx, y0 + 42 + k * 20);
    }
  }

  float ty = y0 + 42 + P * 20 + 8;
  if (shownCols == cols) {
    fill(210, 40, 40);
    textSize(17);
    text("최적 합 = " + bestTotal + "     배치 " + pathText(), tx, ty);
  }
  fill(30);
  textSize(14);
  text(myStatus(), tx, ty + 24);
  fill(30, 130, 60);
  text(verifyMsg, tx, ty + 46);

  fill(130);
  textSize(12);
  text("SPACE 다음 열 · BACKSPACE 이전 · ENTER 끝까지 · 0 처음 · 클릭 내 돌 놓기 · X 내 돌 지우기 · V 완전 탐색 검증 · R 랜덤 판 · [ ] 열 수",
       tx, height - 24);
}

// =====================================================
// 입력
// =====================================================
void mousePressed() {
  for (int r = 0; r < 3; r++) {
    for (int c = 0; c < cols; c++) {
      float x = colX(c), y = boardY + r * cellH;
      if (mouseX >= x && mouseX <= x + cw && mouseY >= y && mouseY <= y + cellH - 4) {
        mine[r][c] = !mine[r][c];
        return;
      }
    }
  }
}

void keyPressed() {
  if (key == ' ') {
    if (shownCols < cols) shownCols++;
  } else if (key == BACKSPACE) {
    if (shownCols > 0) shownCols--;
  } else if (key == ENTER || key == RETURN) {
    shownCols = cols;
  } else if (key == '0') {
    shownCols = 0;
  } else if (key == 'x' || key == 'X') {
    mine = new boolean[3][cols];
  } else if (key == 'v' || key == 'V') {
    verify();
  } else if (key == 'r' || key == 'R') {
    for (int r = 0; r < 3; r++)
      for (int c = 0; c < cols; c++)
        board[r][c] = int(random(-9, 16));
    solve();
  } else if (key == '[') {
    resizeBoard(cols - 1);
  } else if (key == ']') {
    resizeBoard(cols + 1);
  }
}

void resizeBoard(int m) {
  m = constrain(m, 2, 10);
  if (m == cols) return;
  int[][] nb = new int[3][m];
  for (int r = 0; r < 3; r++)
    for (int c = 0; c < m; c++)
      nb[r][c] = (c < cols) ? board[r][c] : int(random(-9, 16));
  board = nb;
  cols = m;
  solve();
}
