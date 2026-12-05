// =====================================================
// [Homework 7] Minimum Spanning Tree - Kruskal's Algorithm
// -----------------------------------------------------
// 1) 간선을 가중치 오름차순으로 정렬
// 2) 앞에서부터 간선 (u, v)를 보며
//      find(u) != find(v) 이면 MST에 넣고 union(u, v)
//      같으면 사이클이 생기므로 건너뜀
// 3) 간선을 V-1개 고르면 끝
// Disjoint Set : 경로 압축 + 랭크 기준 합치기
//
// 조작법
//   → / SPACE : 다음 단계      ← : 이전 단계
//   P : 자동 재생 ON/OFF       R : 처음 단계로
//   W : 가중치를 무작위로 바꾸기   O : 원래 예제로
//   정점 드래그 : 위치 옮기기
// =====================================================
import java.util.Collections;

// ---------- 간선 ----------
class Edge implements Comparable<Edge> {
  int u, v, w;

  Edge(int u, int v, int w) {
    this.u = u; this.v = v; this.w = w;
  }

  public int compareTo(Edge o) {
    if (w != o.w) return w - o.w;
    if (u != o.u) return u - o.u;
    return v - o.v;
  }

  String label() {
    return name(u) + "-" + name(v);
  }
}

// ---------- 서로소 집합 (Union-Find) ----------
class DisjointSet {
  int[] parent, rank;

  DisjointSet(int n) {
    parent = new int[n];
    rank = new int[n];
    for (int i = 0; i < n; i++) parent[i] = i;
  }

  int find(int x) {                       // 경로 압축
    if (parent[x] != x) parent[x] = find(parent[x]);
    return parent[x];
  }

  boolean union(int a, int b) {           // 랭크가 큰 쪽 아래로 붙임
    int ra = find(a), rb = find(b);
    if (ra == rb) return false;
    if (rank[ra] < rank[rb]) { int t = ra; ra = rb; rb = t; }
    parent[rb] = ra;
    if (rank[ra] == rank[rb]) rank[ra]++;
    return true;
  }
}

// ---------- 한 단계의 상태 기록 ----------
class Snapshot {
  int edge;        // 이번 단계의 간선 번호 (-1: 없음)
  int kind;        // 0 준비, 1 검사, 2 선택, 3 건너뜀, 4 끝
  int[] status;    // 간선별 0 대기 / 1 MST / 2 버림
  int[] root;      // 정점별 대표
  int total, count;
  String title, note, sets;

  Snapshot(int edge, int kind, int[] status, DisjointSet ds, int total, int count, String title, String note) {
    this.edge = edge;
    this.kind = kind;
    this.status = status.clone();
    this.total = total;
    this.count = count;
    this.title = title;
    this.note = note;
    root = new int[V];
    for (int i = 0; i < V; i++) root[i] = ds.find(i);
    sets = setsText(root);
  }
}

// ---------- 그래프 데이터 ----------
int V = 8;
PVector[] pos;
ArrayList<Edge> edges = new ArrayList<Edge>();
int[][] DATA = {   // {u, v, 가중치}  (A=0, B=1, ... H=7)
  {0, 1, 4}, {0, 3, 5}, {1, 4, 3}, {1, 3, 7}, {1, 2, 11},
  {2, 5, 2}, {2, 4, 9}, {3, 4, 6}, {3, 6, 10}, {4, 5, 12},
  {4, 7, 1}, {4, 6, 13}, {5, 7, 8}, {6, 7, 14}
};

ArrayList<Snapshot> timeline = new ArrayList<Snapshot>();
int cursor = 0;
boolean playing = false;
int lastTick = 0;
int growStart = 0;
int dragging = -1;
color[] palette;

void setup() {
  size(960, 660);
  textFont(createFont("Malgun Gothic", 32));   // 맥: "AppleSDGothicNeo-Regular"
  palette = new color[] {
    color(255, 140, 140), color(255, 195, 90), color(140, 205, 130), color(110, 175, 240),
    color(190, 145, 235), color(240, 150, 205), color(120, 210, 205), color(210, 200, 110)
  };
  loadGraph();
}

void loadGraph() {
  pos = new PVector[] {
    new PVector(90, 90),  new PVector(270, 60),  new PVector(460, 90),
    new PVector(80, 260), new PVector(280, 240), new PVector(480, 250),
    new PVector(150, 410), new PVector(400, 410)
  };
  edges.clear();
  for (int[] d : DATA) edges.add(new Edge(d[0], d[1], d[2]));
  Collections.sort(edges);
  buildTimeline();
}

String name(int i) {
  return String.valueOf((char) ('A' + i));
}

// 같은 대표를 가진 정점끼리 묶어서 "{A, B} {C} ..." 형태로
String setsText(int[] root) {
  String s = "";
  boolean[] used = new boolean[V];
  for (int i = 0; i < V; i++) {
    if (used[i]) continue;
    String g = "";
    for (int j = i; j < V; j++) {
      if (root[j] == root[i]) {
        used[j] = true;
        g += (g.length() > 0 ? ", " : "") + name(j);
      }
    }
    s += "{" + g + "}  ";
  }
  return s.trim();
}

// =====================================================
// 크루스칼 실행 → 모든 단계를 타임라인에 기록
// =====================================================
void buildTimeline() {
  timeline.clear();
  DisjointSet ds = new DisjointSet(V);
  int[] status = new int[edges.size()];
  int total = 0, count = 0;

  timeline.add(new Snapshot(-1, 0, status, ds, 0, 0,
    "준비: 간선 " + edges.size() + "개를 가중치 순으로 정렬했습니다",
    "→ 또는 SPACE로 한 단계씩 진행합니다. 처음에는 모든 정점이 각자 하나의 집합입니다."));

  for (int i = 0; i < edges.size() && count < V - 1; i++) {
    Edge e = edges.get(i);
    int ru = ds.find(e.u), rv = ds.find(e.v);

    timeline.add(new Snapshot(i, 1, status, ds, total, count,
      e.label() + " (가중치 " + e.w + ") 검사",
      "find(" + name(e.u) + ") = " + name(ru) + ",  find(" + name(e.v) + ") = " + name(rv)
      + (ru != rv ? "   →  서로 다른 집합" : "   →  같은 집합")));

    if (ds.union(e.u, e.v)) {
      status[i] = 1;
      total += e.w;
      count++;
      timeline.add(new Snapshot(i, 2, status, ds, total, count,
        e.label() + " → MST에 추가",
        "두 집합을 하나로 합쳤습니다  (" + count + " / " + (V - 1) + ")"));
    } else {
      status[i] = 2;
      timeline.add(new Snapshot(i, 3, status, ds, total, count,
        e.label() + " 건너뜀 (사이클)",
        "두 정점이 이미 연결되어 있어서 이 간선을 넣으면 사이클이 생깁니다"));
    }
  }

  if (count == V - 1) {
    timeline.add(new Snapshot(-1, 4, status, ds, total, count,
      "MST 완성!  총 가중치 = " + total,
      "간선 " + count + "개(V-1)를 골랐으므로 남은 간선은 검사하지 않습니다"));
  } else {
    timeline.add(new Snapshot(-1, 4, status, ds, total, count,
      "연결 그래프가 아니어서 신장 트리를 만들 수 없습니다",
      "고른 간선 " + count + "개 (필요: " + (V - 1) + "개)"));
  }
  cursor = 0;
  playing = false;

  // 콘솔 출력
  String mst = "";
  for (int i = 0; i < edges.size(); i++)
    if (status[i] == 1) mst += edges.get(i).label() + "(" + edges.get(i).w + ") ";
  println("MST: " + mst + " / 총 가중치 = " + total);
}

void step(int d) {
  int old = cursor;
  cursor = constrain(cursor + d, 0, timeline.size() - 1);
  if (cursor > old && timeline.get(cursor).kind == 2) growStart = millis();
}

// =====================================================
// 그리기
// =====================================================
void draw() {
  background(248);
  if (playing && millis() - lastTick > 800) {
    if (cursor < timeline.size() - 1) step(1);
    else playing = false;
    lastTick = millis();
  }

  Snapshot s = timeline.get(cursor);
  drawGraph(s);
  drawEdgeTable(s);
  drawStatus(s);
}

void drawGraph(Snapshot s) {
  // 간선
  for (int i = 0; i < edges.size(); i++) {
    Edge e = edges.get(i);
    PVector a = pos[e.u], b = pos[e.v];
    boolean cur = (i == s.edge);
    int st = s.status[i];

    if (cur && s.kind == 1) {                       // 검사 중
      stroke(255, 150, 30);
      strokeWeight(6);
      line(a.x, a.y, b.x, b.y);
    } else if (st == 1) {                           // MST 간선
      float t = (cur && s.kind == 2) ? constrain((millis() - growStart) / 450.0, 0, 1) : 1;
      if (t < 1) {
        stroke(200);
        strokeWeight(2);
        line(a.x, a.y, b.x, b.y);
      }
      stroke(40, 90, 210);
      strokeWeight(5);
      line(a.x, a.y, lerp(a.x, b.x, t), lerp(a.y, b.y, t));
    } else if (st == 2) {                           // 버린 간선
      stroke(cur ? color(225, 70, 70) : color(225));
      strokeWeight(cur ? 3 : 1.5);
      line(a.x, a.y, b.x, b.y);
    } else {                                        // 아직
      stroke(185);
      strokeWeight(2);
      line(a.x, a.y, b.x, b.y);
    }
  }

  // 가중치 라벨
  textAlign(CENTER, CENTER);
  textSize(14);
  for (int i = 0; i < edges.size(); i++) {
    Edge e = edges.get(i);
    float mx = (pos[e.u].x + pos[e.v].x) / 2, my = (pos[e.u].y + pos[e.v].y) / 2;
    boolean rejectedNow = (i == s.edge && s.kind == 3);
    noStroke();
    fill(rejectedNow ? color(255, 220, 220) : color(255));
    rect(mx - 14, my - 11, 28, 22, 5);
    fill(s.status[i] == 2 ? color(185) : color(20));
    text(rejectedNow ? "✕" : str(e.w), mx, my - 1);
  }

  // 정점 : 2개 이상 묶인 집합이면 집합마다 다른 색
  for (int i = 0; i < V; i++) {
    int size = 0;
    for (int j = 0; j < V; j++) if (s.root[j] == s.root[i]) size++;
    fill(size > 1 ? palette[s.root[i] % palette.length] : color(255));
    stroke(dragging == i ? color(40, 90, 210) : color(30));
    strokeWeight(2);
    circle(pos[i].x, pos[i].y, 46);
    fill(0);
    textSize(19);
    text(name(i), pos[i].x, pos[i].y - 2);
  }
}

void drawEdgeTable(Snapshot s) {
  float px = 590, py = 20, pw = 350, ph = 450;
  fill(255);
  stroke(210);
  strokeWeight(1);
  rect(px, py, pw, ph, 8);

  textAlign(LEFT, CENTER);
  fill(0);
  textSize(15);
  text("정렬된 간선", px + 15, py + 22);
  textSize(12);
  fill(120);
  text("순위    간선     가중치     결과", px + 15, py + 46);

  float rowH = min(27, (ph - 70) / (float) edges.size());
  textSize(13);
  for (int i = 0; i < edges.size(); i++) {
    Edge e = edges.get(i);
    float y = py + 62 + i * rowH;
    boolean cur = (i == s.edge);
    int st = s.status[i];

    String result;
    color bg, fg;
    if (cur && s.kind == 1)  { result = "검사 중";       bg = color(255, 228, 185); fg = color(0); }
    else if (st == 1)        { result = "MST";           bg = color(218, 230, 255); fg = color(30, 70, 190); }
    else if (st == 2)        { result = "버림 (사이클)";  bg = color(244);           fg = color(160); }
    else if (s.kind == 4)    { result = "검사 안 함";     bg = color(255);           fg = color(175); }
    else                     { result = "대기";           bg = color(255);           fg = color(110); }
    if (cur && (s.kind == 2 || s.kind == 3)) bg = lerpColor(bg, color(255, 200, 120), 0.45);

    noStroke();
    fill(bg);
    rect(px + 8, y, pw - 16, rowH - 3, 4);
    fill(fg);
    text((i + 1) + ".", px + 18, y + rowH / 2 - 1);
    text(e.label(), px + 62, y + rowH / 2 - 1);
    text(str(e.w), px + 130, y + rowH / 2 - 1);
    text(result, px + 190, y + rowH / 2 - 1);
  }
}

void drawStatus(Snapshot s) {
  float y0 = 485;
  fill(255);
  stroke(210);
  strokeWeight(1);
  rect(20, y0, width - 40, height - y0 - 15, 8);

  textAlign(LEFT, CENTER);
  fill(s.kind == 4 ? color(30, 140, 60) : (s.kind == 3 ? color(200, 60, 50) : color(0)));
  textSize(18);
  text(s.title, 40, y0 + 24);

  fill(70);
  textSize(14);
  text(s.note, 40, y0 + 52);

  fill(0);
  text("현재 집합:  " + s.sets, 40, y0 + 82);

  textAlign(RIGHT, CENTER);
  textSize(16);
  text("MST 간선 " + s.count + " / " + (V - 1) + "     총 가중치 = " + s.total, width - 40, y0 + 24);

  // 진행 막대
  float bx = 40, bw = width - 80, by = y0 + 108;
  noStroke();
  fill(230);
  rect(bx, by, bw, 8, 4);
  fill(40, 90, 210);
  rect(bx, by, bw * cursor / (float) (timeline.size() - 1), 8, 4);

  textAlign(LEFT, CENTER);
  textSize(12);
  fill(125);
  text("단계 " + cursor + " / " + (timeline.size() - 1) + "   ·   → / SPACE 다음 · ← 이전 · P 자동(" + (playing ? "ON" : "OFF")
       + ") · R 처음 · W 가중치 무작위 · O 원래 예제 · 정점 드래그로 이동", 40, y0 + 135);
}

// =====================================================
// 입력
// =====================================================
void randomWeights() {
  for (Edge e : edges) e.w = int(random(1, 21));
  Collections.sort(edges);
  buildTimeline();
}

void keyPressed() {
  if (key == CODED) {
    if (keyCode == RIGHT) { step(1); playing = false; }
    else if (keyCode == LEFT) { step(-1); playing = false; }
  } else if (key == ' ') {
    step(1);
    playing = false;
  } else if (key == 'p' || key == 'P') {
    if (cursor == timeline.size() - 1) cursor = 0;
    playing = !playing;
    lastTick = millis();
  } else if (key == 'r' || key == 'R') {
    cursor = 0;
    playing = false;
  } else if (key == 'w' || key == 'W') {
    randomWeights();
  } else if (key == 'o' || key == 'O') {
    loadGraph();
  }
}

void mousePressed() {
  for (int i = 0; i < V; i++) {
    if (dist(mouseX, mouseY, pos[i].x, pos[i].y) < 24) {
      dragging = i;
      return;
    }
  }
}

void mouseDragged() {
  if (dragging >= 0) pos[dragging].set(constrain(mouseX, 30, 555), constrain(mouseY, 30, 455));
}

void mouseReleased() {
  dragging = -1;
}
