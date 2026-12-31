#!/usr/bin/env python3
"""Fetch GitHub repository traffic and render a historical SVG chart."""
import datetime as dt
import json
import os
import urllib.request
from pathlib import Path
from xml.sax.saxutils import escape

ROOT = Path(__file__).resolve().parents[2]
DATA = ROOT / "analytics" / "traffic.json"
SVG = ROOT / "docs" / "views.svg"
OWNER = os.environ.get("GITHUB_REPOSITORY", "aarnavshrivastava96-prog/GlitzAI")
TOKEN = os.environ["TRAFFIC_TOKEN"]

def fetch_traffic():
    url = f"https://api.github.com/repos/{OWNER}/traffic/views"
    request = urllib.request.Request(url, headers={
        "Authorization": f"Bearer {TOKEN}",
        "Accept": "application/vnd.github+json",
        "X-GitHub-Api-Version": "2022-11-28",
        "User-Agent": "GlitzAI-Traffic-Dashboard",
    })
    with urllib.request.urlopen(request, timeout=30) as response:
        return json.load(response)

def main():
    DATA.parent.mkdir(parents=True, exist_ok=True)
    SVG.parent.mkdir(parents=True, exist_ok=True)
    old = json.loads(DATA.read_text()) if DATA.exists() else {"daily": {}}
    daily = old.get("daily", {})
    payload = fetch_traffic()
    for point in payload.get("views", []):
        timestamp = point["timestamp"]
        if isinstance(timestamp, str):
            try:
                parsed = dt.datetime.fromisoformat(timestamp.replace("Z", "+00:00"))
                if parsed.tzinfo is None:
                    parsed = parsed.replace(tzinfo=dt.timezone.utc)
                day = parsed.astimezone(dt.timezone.utc).date().isoformat()
            except ValueError:
                day = dt.datetime.fromtimestamp(float(timestamp), dt.timezone.utc).date().isoformat()
        else:
            day = dt.datetime.fromtimestamp(float(timestamp), dt.timezone.utc).date().isoformat()
        daily[day] = {"views": int(point["count"]), "uniques": int(point["uniques"])}
    daily = dict(sorted(daily.items()))
    DATA.write_text(json.dumps({"repository": OWNER, "updated_at": dt.datetime.now(dt.timezone.utc).isoformat(), "daily": daily}, indent=2) + "\n")
    render(daily)

def render(daily):
    rows = list(daily.items())[-60:]
    width, height = 1000, 520
    left, right, top, bottom = 82, 36, 92, 105
    plot_w, plot_h = width-left-right, height-top-bottom
    values = [v["views"] for _, v in rows]
    max_y = max(5, ((max(values or [0]) + 4) // 5) * 5)
    n = max(1, len(rows))
    pts = []
    for i, (day, item) in enumerate(rows):
        x = left + (plot_w * i / max(1, n-1))
        y = top + plot_h * (1 - item["views"] / max_y)
        pts.append((x, y, day, item["views"]))
    total = sum(values)
    unique_total = sum(v["uniques"] for _, v in rows)
    last = values[-1] if values else 0
    prev = values[-2] if len(values) > 1 else 0
    change = last - prev
    trend = "#16834a" if change >= 0 else "#d83b35"
    out = [f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {width} {height}" role="img" aria-labelledby="title desc">',
      '<title id="title">GlitzAI GitHub repository views</title>',
      '<desc id="desc">Daily repository views collected from GitHub traffic analytics.</desc>',
      '<defs><linearGradient id="area" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#16834a" stop-opacity=".25"/><stop offset="1" stop-color="#16834a" stop-opacity="0"/></linearGradient></defs>',
      '<rect width="100%" height="100%" rx="18" fill="#ffffff"/>',
      '<text x="42" y="48" font-family="Arial,sans-serif" font-size="27" font-weight="700" fill="#202124">GlitzAI repository views</text>',
      '<text x="42" y="75" font-family="Arial,sans-serif" font-size="13" fill="#687078">aarnavshrivastava96-prog / GlitzAI · daily GitHub traffic</text>',
      f'<text x="{left}" y="128" font-family="Arial,sans-serif" font-size="34" font-weight="700" fill="#202124">{total:,}</text>',
      f'<text x="{left+115}" y="128" font-family="Arial,sans-serif" font-size="13" fill="#687078">views in {len(rows)} recorded days</text>',
      f'<text x="{width-right}" y="126" text-anchor="end" font-family="Arial,sans-serif" font-size="14" fill="#687078">Latest day: {last:,} views</text>']
    for tick in range(5):
        val = max_y * tick / 4
        y = top + plot_h * (1 - tick/4)
        out.append(f'<line x1="{left}" y1="{y:.1f}" x2="{width-right}" y2="{y:.1f}" stroke="#e9ecef" stroke-width="1"/>')
        out.append(f'<text x="{left-16}" y="{y+5:.1f}" text-anchor="end" font-family="Arial,sans-serif" font-size="13" fill="#687078">{val:.0f}</text>')
    if pts:
        area = f'{pts[0][0]:.1f},{top+plot_h} ' + ' '.join(f'{x:.1f},{y:.1f}' for x,y,_,_ in pts) + f' {pts[-1][0]:.1f},{top+plot_h}'
        out.append(f'<polygon points="{area}" fill="url(#area)"/>')
        for a,b in zip(pts, pts[1:]):
            color = "#16834a" if b[3] >= a[3] else "#d83b35"
            out.append(f'<line x1="{a[0]:.1f}" y1="{a[1]:.1f}" x2="{b[0]:.1f}" y2="{b[1]:.1f}" stroke="{color}" stroke-width="3.5" stroke-linecap="round"/>')
        for i in sorted(set([0, len(pts)//2, len(pts)-1])):
            x,y,day,val=pts[i]
            out.append(f'<text x="{x:.1f}" y="{top+plot_h+30}" text-anchor="middle" font-family="Arial,sans-serif" font-size="12" fill="#687078">{escape(day[5:])}</text>')
        x,y,_,_=pts[-1]
        out.append(f'<circle cx="{x:.1f}" cy="{y:.1f}" r="5" fill="#16834a" stroke="#fff" stroke-width="2"/>')
    else:
        out.append(f'<text x="{width/2}" y="{top+plot_h/2}" text-anchor="middle" font-family="Arial,sans-serif" font-size="17" fill="#687078">Waiting for the first successful traffic sync</text>')
    out += [f'<text x="{left}" y="{height-35}" font-family="Arial,sans-serif" font-size="12" fill="#687078">Unique visitors recorded (sum): {unique_total:,}</text>',
            f'<text x="{width-right}" y="{height-35}" text-anchor="end" font-family="Arial,sans-serif" font-size="12" fill="#687078">Updated {escape(dt.datetime.now(dt.timezone.utc).strftime("%Y-%m-%d %H:%M UTC"))}</text>',
            '</svg>']
    SVG.write_text("\n".join(out) + "\n")

if __name__ == "__main__":
    main()
