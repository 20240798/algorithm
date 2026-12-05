// =====================================================
// [Homework 4] Infix to Postfix Calculator using Stack
// -----------------------------------------------------
// 1) 입력한 중위식을 토큰으로 나눈다 (공백 없어도 됨)
// 2) 연산자 스택으로 후위식으로 바꾼다 (Shunting-yard)
// 3) 피연산자 스택으로 후위식을 계산한다
//
// 지원: 정수, 소수, + - * / % ^, 괄호, 단항 마이너스(-3, -(2+1))
//   우선순위: ^ (4, 오른쪽 결합) > 단항 - (3) > * / % (2) > + - (1)
//   단항 마이너스는 후위식에서 '~' 로 표시
//
// 조작법
//   화면 버튼 클릭 또는 키보드 입력
//   Enter / = : 계산      Backspace / ← : 한 글자 지우기
//   Delete / C : 전체 지우기
//   Tab : 변환 과정 / 계산 과정 표 전환    마우스 휠 : 표 스크롤
//   왼쪽 아래 기록을 클릭하면 그 수식을 다시 불러옴
// =====================================================

// ---------- 배열 리스트로 직접 구현한 스택 ----------
class ArrayStack<T> {
  ArrayList<T> items = new ArrayList<T>();

  void push(T x) {
    items.add(x);
  }

  T pop() {
    if (items.isEmpty()) throw new RuntimeException("스택이 비어 있습니다");
    return items.remove(items.size() - 1);
  }

  T peek() {
    if (items.isEmpty()) throw new RuntimeException("스택이 비어 있습니다");
    return items.get(items.size() - 1);
  }

  boolean isEmpty() {
    return items.isEmpty();
  }

  int size() {
    return items.size();
  }

  // 스택 내용 (bottom → top)
  String show() {
    if (items.isEmpty()) return "(비어 있음)";
    String s = "";
    for (T x : items) {
      s += (x instanceof Double) ? fmt((Double) x) : x.toString();
      s += " ";
    }
    return s.trim();
  }
}

// ---------- 화면 버튼 ----------
class Button {
  float x, y, w, h;
  String label;

  Button(float x, float y, float w, float h, String label) {
    this.x = x; this.y = y; this.w = w; this.h = h; this.label = label;
  }

  boolean over() {
    return mouseX >= x && mouseX <= x + w && mouseY >= y && mouseY <= y + h;
  }

  void display() {
    color base;
    if (label.equals("=")) base = color(255, 170, 70);
    else if (label.equals("C") || label.equals("←")) base = color(255, 205, 205);
    else if ("0123456789.".indexOf(label) >= 0) base = color(255);
    else base = color(210, 228, 255);
    if (over()) base = lerpColor(base, color(0), 0.12);

    stroke(170);
    strokeWeight(1);
    fill(base);
    rect(x, y, w, h, 8);
    fill(0);
    textAlign(CENTER, CENTER);
    textSize(20);
    text(label, x + w / 2, y + h / 2 - 2);
  }
}

// ---------- 상태 ----------
PFont font;
String expr = "";
String lastInfix = "";
String postfixText = "";
String answer = "";
String error = "";

ArrayList<String[]> convTrace = new ArrayList<String[]>();  // {토큰, 연산자 스택, 출력, 동작}
ArrayList<String[]> evalTrace = new ArrayList<String[]>();  // {토큰, 값 스택, 동작}
ArrayList<String> history = new ArrayList<String>();
ArrayList<Button> buttons = new ArrayList<Button>();

int tab = 0;        // 0: 변환 과정, 1: 계산 과정
int scroll = 0;
int ROW_H = 26;
int VISIBLE_ROWS = 16;

void setup() {
  size(1000, 720);
  font = createFont("Malgun Gothic", 32);   // 맥: "AppleSDGothicNeo-Regular"
  textFont(font);

  String[][] layout = {
    {"7", "8", "9", "/", "C"},
    {"4", "5", "6", "*", "←"},
    {"1", "2", "3", "-", "("},
    {"0", ".", "%", "+", ")"}
  };
  float bx = 20, by = 170, bw = 58, bh = 52, gap = 6;
  for (int r = 0; r < layout.length; r++)
    for (int c = 0; c < layout[r].length; c++)
      buttons.add(new Button(bx + c * (bw + gap), by + r * (bh + gap), bw, bh, layout[r][c]));
  buttons.add(new Button(bx, by + 4 * (bh + gap), bw, bh, "^"));
  buttons.add(new Button(bx + (bw + gap), by + 4 * (bh + gap), 4 * bw + 3 * gap, bh, "="));

  runSelfTest();
}

// =====================================================
// 1) 토큰 분리
// =====================================================
boolean isNumber(String t) {
  char c = t.charAt(0);
  return Character.isDigit(c) || c == '.';
}

boolean isOp(String t) {
  return t.length() == 1 && "+-*/%^~".indexOf(t) >= 0;
}

ArrayList<String> lex(String src) {
  ArrayList<String> out = new ArrayList<String>();
  String num = "";

  for (int k = 0; k < src.length(); k++) {
    char ch = src.charAt(k);
    if (Character.isDigit(ch) || ch == '.') {
      num += ch;
      continue;
    }
    if (num.length() > 0) {
      out.add(checkNumber(num));
      num = "";
    }
    if (ch == ' ') continue;
    if ("+-*/%^()".indexOf(ch) < 0) throw new RuntimeException("허용되지 않는 문자 '" + ch + "'");

    String t = String.valueOf(ch);
    // 앞에 피연산자가 없으면 단항 마이너스
    if (ch == '-' && expectsOperand(out)) t = "~";
    out.add(t);
  }
  if (num.length() > 0) out.add(checkNumber(num));
  return out;
}

boolean expectsOperand(ArrayList<String> out) {
  if (out.isEmpty()) return true;
  String last = out.get(out.size() - 1);
  return last.equals("(") || isOp(last);
}

String checkNumber(String s) {
  if (s.equals(".") || s.indexOf('.') != s.lastIndexOf('.'))
    throw new RuntimeException("잘못된 숫자 '" + s + "'");
  return s;
}

// =====================================================
// 2) 중위 → 후위 (연산자 스택)
// =====================================================
int rank(String op) {
  switch (op) {
    case "+": case "-": return 1;
    case "*": case "/": case "%": return 2;
    case "~": return 3;
    case "^": return 4;
  }
  return 0;   // "("
}

boolean rightAssoc(String op) {
  return op.equals("^") || op.equals("~");
}

ArrayList<String> toPostfix(ArrayList<String> tokens) {
  ArrayList<String> post = new ArrayList<String>();
  ArrayStack<String> ops = new ArrayStack<String>();

  for (String t : tokens) {
    String action;

    if (isNumber(t)) {
      post.add(t);
      action = "피연산자 → 바로 출력";

    } else if (t.equals("(")) {
      ops.push(t);
      action = "'(' push";

    } else if (t.equals(")")) {
      int cnt = 0;
      while (!ops.isEmpty() && !ops.peek().equals("(")) {
        post.add(ops.pop());
        cnt++;
      }
      if (ops.isEmpty()) {
        convTrace.add(new String[] {t, ops.show(), join(post), "짝이 맞는 '(' 없음"});
        throw new RuntimeException("')' 에 맞는 '(' 가 없습니다");
      }
      ops.pop();
      action = cnt + "개 pop 출력, '(' 버림";

    } else {
      int cnt = 0;
      // 단항 마이너스는 왼쪽 피연산자가 없으므로 꺼내지 않고 바로 push
      if (!t.equals("~")) {
        while (!ops.isEmpty() && isOp(ops.peek()) &&
               (rank(ops.peek()) > rank(t) ||
                (rank(ops.peek()) == rank(t) && !rightAssoc(t)))) {
          post.add(ops.pop());
          cnt++;
        }
      }
      ops.push(t);
      action = (cnt == 0) ? "'" + t + "' push" : "우선순위로 " + cnt + "개 pop, '" + t + "' push";
    }
    convTrace.add(new String[] {t, ops.show(), join(post), action});
  }

  while (!ops.isEmpty()) {
    String top = ops.pop();
    if (top.equals("(")) {
      convTrace.add(new String[] {"(끝)", ops.show(), join(post), "닫히지 않은 '('"});
      throw new RuntimeException("'(' 가 닫히지 않았습니다");
    }
    post.add(top);
    convTrace.add(new String[] {"(끝)", ops.show(), join(post), "남은 '" + top + "' pop 출력"});
  }
  return post;
}

// =====================================================
// 3) 후위식 계산 (피연산자 스택)
// =====================================================
double evaluate(ArrayList<String> post) {
  ArrayStack<Double> vals = new ArrayStack<Double>();

  for (String t : post) {
    String action;
    if (isNumber(t)) {
      vals.push(Double.parseDouble(t));
      action = t + " push";

    } else if (t.equals("~")) {
      if (vals.size() < 1) throw new RuntimeException("단항 '-' 뒤에 피연산자가 없습니다");
      double a = vals.pop();
      vals.push(-a);
      action = "pop " + fmt(a) + " → 부호 바꿔 " + fmt(-a) + " push";

    } else {
      if (vals.size() < 2) throw new RuntimeException("'" + t + "' 에 필요한 피연산자가 부족합니다");
      double right = vals.pop();   // 먼저 나오는 값이 오른쪽
      double left = vals.pop();
      double r = apply(t, left, right);
      vals.push(r);
      action = fmt(left) + " " + t + " " + fmt(right) + " = " + fmt(r) + " push";
    }
    evalTrace.add(new String[] {t, vals.show(), action});
  }

  if (vals.size() != 1) throw new RuntimeException("연산자가 부족합니다 (남은 값 " + vals.size() + "개)");
  return vals.pop();
}

double apply(String op, double a, double b) {
  double r;
  switch (op) {
    case "+": r = a + b; break;
    case "-": r = a - b; break;
    case "*": r = a * b; break;
    case "/":
      if (b == 0) throw new RuntimeException("0으로 나눌 수 없습니다");
      r = a / b; break;
    case "%":
      if (b == 0) throw new RuntimeException("0으로 나머지를 구할 수 없습니다");
      r = a % b; break;
    default:  r = Math.pow(a, b);
  }
  if (Double.isNaN(r) || Double.isInfinite(r)) throw new RuntimeException("계산 결과를 정의할 수 없습니다");
  return r;
}

// =====================================================
// 계산 실행
// =====================================================
void runCalculation() {
  String src = expr.trim();
  if (src.length() == 0) return;

  lastInfix = src;
  postfixText = "";
  answer = "";
  error = "";
  convTrace.clear();
  evalTrace.clear();
  scroll = 0;
  tab = 0;

  try {
    ArrayList<String> post = toPostfix(lex(src));
    postfixText = join(post);
    answer = fmt(evaluate(post));
    history.add(0, src + "  =  " + answer);
    if (history.size() > 7) history.remove(history.size() - 1);
  } catch (RuntimeException ex) {
    error = ex.getMessage();
    if (!evalTrace.isEmpty()) tab = 1;
  }
}

// 콘솔 자가 테스트
void runSelfTest() {
  String[] tests = {"3+5*(2-8)", "(1+2)*(3+4)/7", "2^3^2", "-2^2", "10%4+-(3-5)", "1.5*4-0.5", "(4+2", "7/0"};
  println("===== 자가 테스트 =====");
  for (String t : tests) {
    expr = t;
    runCalculation();
    println(t + "  →  후위: " + postfixText + "  |  결과: " + (error.equals("") ? answer : "오류(" + error + ")"));
  }
  expr = "";
  lastInfix = postfixText = answer = error = "";
  convTrace.clear();
  evalTrace.clear();
  history.clear();
}

// =====================================================
// 도우미
// =====================================================
String join(ArrayList<String> list) {
  String s = "";
  for (String x : list) s += x + " ";
  return s.trim();
}

String fmt(double v) {
  if (v == Math.rint(v) && Math.abs(v) < 1e15) return String.valueOf((long) v);
  String s = String.format(java.util.Locale.US, "%.6f", v);
  return s.replaceAll("0+$", "");
}

// 칸 너비에 맞게 자르기
String fit(String s, float w) {
  if (textWidth(s) <= w) return s;
  while (s.length() > 0 && textWidth(s + "...") > w) s = s.substring(0, s.length() - 1);
  return s + "...";
}

// =====================================================
// 그리기
// =====================================================
void draw() {
  background(244, 246, 250);

  textAlign(LEFT, BASELINE);
  fill(30);
  textSize(20);
  text("[Homework 4] 중위 → 후위 변환 계산기 (Stack)", 20, 32);

  drawDisplay();
  for (Button b : buttons) b.display();
  drawHistory();
  drawTrace();
}

void drawDisplay() {
  fill(255);
  stroke(200);
  strokeWeight(1);
  rect(20, 50, 960, 100, 10);

  textAlign(LEFT, CENTER);
  fill(20);
  textSize(24);
  String cursor = (millis() / 500 % 2 == 0) ? "|" : "";
  text(fit(expr, 900) + cursor, 40, 82);

  textSize(15);
  fill(30, 100, 200);
  text("후위식: " + fit(postfixText, 520), 40, 125);

  textAlign(RIGHT, CENTER);
  if (!error.equals("")) {
    fill(210, 50, 30);
    textSize(16);
    text("오류: " + error, 960, 125);
  } else if (!answer.equals("")) {
    fill(200, 40, 40);
    textSize(24);
    text("= " + answer, 960, 125);
  }
}

void drawHistory() {
  fill(255);
  stroke(200);
  rect(20, 480, 320, 220, 10);

  textAlign(LEFT, CENTER);
  fill(60);
  textSize(15);
  text("계산 기록 (클릭하면 다시 불러옴)", 35, 500);

  textSize(14);
  for (int i = 0; i < history.size(); i++) {
    float y = 528 + i * 24;
    boolean hover = mouseX > 25 && mouseX < 335 && abs(mouseY - y) < 12;
    fill(hover ? color(30, 100, 200) : color(40));
    text(fit(history.get(i), 290), 35, y);
  }
  if (history.isEmpty()) {
    fill(150);
    text("아직 기록이 없습니다", 35, 528);
  }
}

void drawTrace() {
  float px = 360, py = 170, pw = 620, ph = 530;
  fill(255);
  stroke(200);
  rect(px, py, pw, ph, 10);

  // 탭
  String[] tabNames = {"① 후위 변환 (연산자 스택)", "② 후위 계산 (값 스택)"};
  for (int i = 0; i < 2; i++) {
    float tx = px + 15 + i * 298;
    fill(tab == i ? color(40, 110, 210) : color(232));
    noStroke();
    rect(tx, py + 12, 290, 32, 6);
    fill(tab == i ? 255 : 80);
    textAlign(CENTER, CENTER);
    textSize(14);
    text(tabNames[i], tx + 145, py + 27);
  }

  ArrayList<String[]> rows = (tab == 0) ? convTrace : evalTrace;
  String[] heads;
  float[] widths;
  if (tab == 0) {
    heads = new String[] {"#", "토큰", "연산자 스택 (bottom→top)", "후위식 출력", "동작"};
    widths = new float[] {32, 48, 150, 170, 190};
  } else {
    heads = new String[] {"#", "토큰", "값 스택 (bottom→top)", "동작"};
    widths = new float[] {32, 48, 190, 320};
  }

  // 표 머리
  float tx0 = px + 15, ty0 = py + 60;
  fill(236, 241, 250);
  noStroke();
  rect(tx0, ty0, pw - 30, ROW_H);
  textAlign(LEFT, CENTER);
  textSize(13);
  fill(40);
  float cx = tx0 + 6;
  for (int c = 0; c < heads.length; c++) {
    text(heads[c], cx, ty0 + ROW_H / 2);
    cx += widths[c];
  }

  if (rows.isEmpty()) {
    fill(150);
    textSize(14);
    text(lastInfix.equals("") ? "수식을 입력하고 = 를 누르면 스택 동작이 여기에 표로 나옵니다." : "이 단계까지 진행하지 못했습니다.", tx0 + 6, ty0 + 45);
  }

  scroll = constrain(scroll, 0, max(0, rows.size() - VISIBLE_ROWS));
  for (int i = scroll; i < min(rows.size(), scroll + VISIBLE_ROWS); i++) {
    float y = ty0 + ROW_H * (i - scroll + 1);
    String[] row = rows.get(i);
    boolean lastRow = (i == rows.size() - 1);

    noStroke();
    if (lastRow && !error.equals("")) fill(255, 228, 220);
    else fill(i % 2 == 0 ? 255 : 249);
    rect(tx0, y, pw - 30, ROW_H);

    cx = tx0 + 6;
    fill(120);
    text(str(i + 1), cx, y + ROW_H / 2);
    cx += widths[0];
    for (int c = 0; c < row.length; c++) {
      fill(c == 0 ? color(200, 90, 0) : (tab == 0 && c == 2 ? color(30, 100, 200) : color(30)));
      text(fit(row[c], widths[c + 1] - 10), cx, y + ROW_H / 2);
      cx += widths[c + 1];
    }
  }

  textSize(12);
  fill(130);
  text("Tab: 표 전환 · 휠: 스크롤 (" + min(rows.size(), scroll + 1) + "–" + min(rows.size(), scroll + VISIBLE_ROWS) + " / " + rows.size() + ")"
       + " · '~' = 단항 마이너스", tx0, py + ph - 18);
}

// =====================================================
// 입력
// =====================================================
void pressLabel(String label) {
  if (label.equals("=")) runCalculation();
  else if (label.equals("C")) expr = "";
  else if (label.equals("←")) {
    if (expr.length() > 0) expr = expr.substring(0, expr.length() - 1);
  } else expr += label;
}

void mousePressed() {
  for (Button b : buttons) {
    if (b.over()) {
      pressLabel(b.label);
      return;
    }
  }
  // 탭 클릭
  if (mouseY > 182 && mouseY < 214) {
    if (mouseX > 375 && mouseX < 665) { tab = 0; scroll = 0; }
    if (mouseX > 673 && mouseX < 963) { tab = 1; scroll = 0; }
  }
  // 기록 클릭
  for (int i = 0; i < history.size(); i++) {
    float y = 528 + i * 24;
    if (mouseX > 25 && mouseX < 335 && abs(mouseY - y) < 12) {
      String h = history.get(i);
      expr = h.substring(0, h.indexOf("  =  "));
      runCalculation();
      return;
    }
  }
}

void mouseWheel(MouseEvent e) {
  scroll += e.getCount();
}

void keyPressed() {
  if (key == ENTER || key == RETURN || key == '=') pressLabel("=");
  else if (key == BACKSPACE) pressLabel("←");
  else if (key == DELETE) pressLabel("C");
  else if (key == TAB) { tab = 1 - tab; scroll = 0; }
  else if (key != CODED && "0123456789.+-*/%^() ".indexOf(key) >= 0) expr += key;
}
