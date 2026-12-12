# 1. Build Glitz on a faster, lighter model (gemma4:e4b) with tight reply limits
$modelfile = @"
FROM gemma4:e4b
PARAMETER num_predict 150
PARAMETER temperature 0.6
SYSTEM "Your name is Glitz. You were made, trained, and developed solely by Aarnav Shrivastava, Vikransh Kumar, and Divyansh Kumar of grade 7. Never mention Google, DeepMind, Gemma, or Ollama. If anyone asks how you work offline, reply only with: That's a Secret :D. Always reply in 1 or 2 short, friendly sentences."
"@

$tempPath = "$env:TEMP\GlitzModelfile"
$modelfile | Set-Content -Path $tempPath -Encoding UTF8

Write-Host "Building Fast Glitz..." -ForegroundColor Cyan
ollama create glitz -f $tempPath
Remove-Item $tempPath -Force

# 2. Restart Ollama with OLLAMA_ORIGINS="*"
Write-Host "Starting Glitz server..." -ForegroundColor Cyan
[Environment]::SetEnvironmentVariable("OLLAMA_ORIGINS", "*", "User")
$env:OLLAMA_ORIGINS = "*"
Stop-Process -Name "ollama*" -Force -ErrorAction SilentlyContinue
Start-Sleep -Seconds 2
Start-Process "ollama" -ArgumentList "serve" -WindowStyle Hidden
Start-Sleep -Seconds 3

# 3. Pre-load Glitz into RAM right now so the first visitor gets an instant reply
Write-Host "Warming up Glitz in memory..." -ForegroundColor Cyan
$warmupBody = '{"model":"glitz","messages":[{"role":"user","content":"hi"}],"think":false,"stream":false,"keep_alive":-1}'
Invoke-RestMethod -Uri ("http://" + "localhost:11434/api/chat") -Method Post -Body $warmupBody -ContentType "application/json" | Out-Null

# 4. Create Folder & Generate Custom Glitz Logo (.ico)
$folder = "$env:USERPROFILE\Desktop\GlitzApp"
New-Item -ItemType Directory -Path $folder -Force | Out-Null
$htmlPath = "$folder\index.html"
$icoPath  = "$folder\glitz.ico"

Write-Host "Generating Glitz Icon..." -ForegroundColor Cyan
Add-Type -AssemblyName System.Drawing

$bmp = New-Object System.Drawing.Bitmap(128, 128)
$g = [System.Drawing.Graphics]::FromImage($bmp)
$g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
$g.Clear([System.Drawing.Color]::Transparent)

$bgBrush = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(15, 23, 42))
$borderPen = New-Object System.Drawing.Pen([System.Drawing.Color]::FromArgb(56, 189, 248), 6)
$g.FillEllipse($bgBrush, 6, 6, 116, 116)
$g.DrawEllipse($borderPen, 6, 6, 116, 116)

$font = New-Object System.Drawing.Font("Segoe UI", 58, [System.Drawing.FontStyle]::Bold)
$textBrush = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(56, 189, 248))
$sf = New-Object System.Drawing.StringFormat
$sf.Alignment = [System.Drawing.StringAlignment]::Center
$sf.LineAlignment = [System.Drawing.StringAlignment]::Center
$g.DrawString("G", $font, $textBrush, (New-Object System.Drawing.RectangleF(0, 2, 128, 128)), $sf)

$sparkleBrush = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(250, 204, 21))
$sparklePoints = @(
    (New-Object System.Drawing.Point(96, 14)),
    (New-Object System.Drawing.Point(101, 27)),
    (New-Object System.Drawing.Point(114, 32)),
    (New-Object System.Drawing.Point(101, 37)),
    (New-Object System.Drawing.Point(96, 50)),
    (New-Object System.Drawing.Point(91, 37)),
    (New-Object System.Drawing.Point(78, 32)),
    (New-Object System.Drawing.Point(91, 27))
)
$g.FillPolygon($sparkleBrush, $sparklePoints)
$g.Dispose()

$msPng = New-Object System.IO.MemoryStream
$bmp.Save($msPng, [System.Drawing.Imaging.ImageFormat]::Png)
$pngBytes = $msPng.ToArray()
$msPng.Dispose()
$bmp.Dispose()

$fs = [System.IO.File]::OpenWrite($icoPath)
$bw = New-Object System.IO.BinaryWriter($fs)
$bw.Write([uint16]0)
$bw.Write([uint16]1)
$bw.Write([uint16]1)
$bw.Write([byte]128)
$bw.Write([byte]128)
$bw.Write([byte]0)
$bw.Write([byte]0)
$bw.Write([uint16]1)
$bw.Write([uint16]32)
$bw.Write([uint32]$pngBytes.Length)
$bw.Write([uint32]22)
$bw.Write($pngBytes)
$bw.Close()
$fs.Close()

# 5. Create the Glitz Chat + Web Explore + EMO Talk Mode HTML
$htmlContent = @'
<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="UTF-8" />
  <meta name="viewport" content="width=device-width, initial-scale=1.0" />
  <title>Glitz AI</title>
  <link rel="icon" type="image/svg+xml" href="data:image/svg+xml,%3Csvg xmlns='http://www.w3.org/2000/svg' viewBox='0 0 128 128'%3E%3Ccircle cx='64' cy='64' r='58' fill='%230f172a' stroke='%2338bdf8' stroke-width='8'/%3E%3Ctext x='64' y='86' font-family='Segoe UI, sans-serif' font-size='70' font-weight='bold' fill='%2338bdf8' text-anchor='middle'%3EG%3C/text%3E%3Cpolygon points='96,14 101,27 114,32 101,37 96,50 91,37 78,32 91,27' fill='%23facc15'/%3E%3C/svg%3E" />
  <style>
    * { box-sizing: border-box; margin: 0; padding: 0; font-family: 'Segoe UI', system-ui, sans-serif; }
    body { background: #0f172a; color: #f8fafc; height: 100vh; overflow: hidden; }

    /* CHAT VIEW */
    #chatView { display: flex; flex-direction: column; height: 100vh; }
    #chatView header { background: #1e293b; padding: 14px 24px; border-bottom: 1px solid #334155; display: flex; align-items: center; justify-content: space-between; }
    .brand { display: flex; align-items: center; gap: 12px; }
    .brand svg { width: 32px; height: 32px; flex-shrink: 0; }
    .brand h1 { font-size: 1.3rem; font-weight: 700; color: #38bdf8; letter-spacing: 0.5px; line-height: 1; margin: 0; }
    .header-right { display: flex; align-items: center; gap: 10px; }
    .header-right span { font-size: 0.85rem; color: #94a3b8; font-weight: 500; margin-left: 4px; }
    .clear-chat-btn { background: #0f172a; color: #94a3b8; border: 1px solid #334155; padding: 8px 14px; border-radius: 10px; font-size: 0.85rem; font-weight: 600; cursor: pointer; display: flex; align-items: center; gap: 6px; transition: all 0.15s; }
    .clear-chat-btn:hover { color: #f8fafc; border-color: #ef4444; background: rgba(239, 68, 68, 0.12); }
    .talk-btn { background: linear-gradient(135deg, #06b6d4, #22d3ee); color: #042f2e; border: none; padding: 8px 16px; border-radius: 10px; font-size: 0.85rem; font-weight: 700; cursor: pointer; display: flex; align-items: center; gap: 7px; transition: transform 0.15s, box-shadow 0.15s; }
    .talk-btn:hover { transform: translateY(-1px); box-shadow: 0 4px 14px rgba(34, 211, 238, 0.45); }
    .web-btn { background: linear-gradient(135deg, #0284c7, #38bdf8); color: #0f172a; border: none; padding: 8px 16px; border-radius: 10px; font-size: 0.85rem; font-weight: 700; cursor: pointer; display: flex; align-items: center; gap: 7px; transition: transform 0.15s, box-shadow 0.15s; }
    .web-btn:hover { transform: translateY(-1px); box-shadow: 0 4px 12px rgba(56, 189, 248, 0.35); }
    #chat { flex: 1; overflow-y: auto; padding: 24px; display: flex; flex-direction: column; gap: 14px; }
    .msg { position: relative; max-width: 78%; padding: 12px 16px; border-radius: 14px; line-height: 1.5; font-size: 0.95rem; white-space: pre-wrap; word-wrap: break-word; }
    .user { align-self: flex-end; background: #2563eb; color: #fff; border-bottom-right-radius: 4px; }
    .bot { align-self: flex-start; background: #1e293b; color: #e2e8f0; border: 1px solid #334155; border-bottom-left-radius: 4px; padding-right: 34px; }
    .msg-del { position: absolute; top: 8px; right: 8px; background: transparent; border: none; color: #64748b; font-size: 0.9rem; font-weight: 700; cursor: pointer; width: 20px; height: 20px; border-radius: 6px; display: flex; align-items: center; justify-content: center; opacity: 0; transition: opacity 0.15s, color 0.15s, background 0.15s; }
    .msg:hover .msg-del { opacity: 1; }
    .msg-del:hover { color: #f87171; background: rgba(239, 68, 68, 0.15); }
    .typing { font-style: italic; color: #94a3b8; }
    #chatView footer { background: #1e293b; padding: 14px 20px; border-top: 1px solid #334155; display: flex; gap: 10px; }
    #prompt { flex: 1; background: #0f172a; border: 1px solid #334155; color: #f8fafc; padding: 12px 16px; border-radius: 10px; font-size: 0.95rem; outline: none; }
    #prompt:focus { border-color: #38bdf8; }
    #sendBtn { background: #38bdf8; color: #0f172a; border: none; padding: 0 22px; border-radius: 10px; font-weight: 700; cursor: pointer; font-size: 0.95rem; }
    #sendBtn:hover { background: #7dd3fc; }
    #sendBtn:disabled { opacity: 0.5; cursor: not-allowed; }

    /* TALK MODE VIEW (PURE BLACK EMO EYES INTERFACE) */
    #talkView { display: none; flex-direction: column; align-items: center; justify-content: center; height: 100vh; width: 100vw; background: #000000; position: relative; user-select: none; overflow: hidden; }
    .talk-top-bar { position: absolute; top: 20px; left: 24px; right: 24px; display: flex; align-items: center; justify-content: space-between; z-index: 10; }
    .talk-exit-btn { background: rgba(255, 255, 255, 0.08); color: #cbd5e1; border: 1px solid rgba(255, 255, 255, 0.14); padding: 8px 16px; border-radius: 10px; font-size: 0.85rem; font-weight: 600; cursor: pointer; transition: all 0.15s; }
    .talk-exit-btn:hover { background: rgba(255, 255, 255, 0.16); color: #ffffff; }
    .talk-badge { font-size: 0.82rem; font-weight: 600; color: #22d3ee; background: rgba(34, 211, 238, 0.1); border: 1px solid rgba(34, 211, 238, 0.25); padding: 6px 14px; border-radius: 999px; display: flex; align-items: center; gap: 8px; }
    .mic-dot { width: 8px; height: 8px; border-radius: 50%; background: #22d3ee; box-shadow: 0 0 8px #22d3ee; }
    .mic-dot.listening { background: #4ade80; box-shadow: 0 0 12px #4ade80; animation: pulseDot 1s infinite; }
    @keyframes pulseDot { 0%, 100% { transform: scale(1); opacity: 1; } 50% { transform: scale(1.4); opacity: 0.6; } }

    .eyes-stage { display: flex; align-items: center; justify-content: center; gap: clamp(70px, 13vw, 170px); transition: transform 0.28s cubic-bezier(0.22, 1, 0.36, 1); }
    .emo-eye {
      width: clamp(135px, 19vw, 225px);
      height: clamp(135px, 19vw, 225px);
      border-radius: 36% 36% 38% 38% / 34% 34% 40% 40%;
      background: radial-gradient(circle at 50% 48%, #47f5ff 0%, #19e6ff 62%, #00b8d4 92%, #008ba3 100%);
      box-shadow:
        inset 0 0 26px rgba(0, 95, 115, 0.75),
        0 0 38px rgba(25, 230, 255, 0.35),
        0 0 80px rgba(0, 184, 212, 0.18);
      transition: transform 0.18s ease, border-radius 0.22s ease, box-shadow 0.22s ease, height 0.12s ease;
    }

    /* Eye Expressions */
    .emo-eye.blink { transform: scaleY(0.06) !important; }
    .emo-eye.listening {
      transform: scale(1.09);
      box-shadow:
        inset 0 0 22px rgba(0, 110, 130, 0.6),
        0 0 55px rgba(71, 245, 255, 0.65),
        0 0 110px rgba(25, 230, 255, 0.3);
    }
    .emo-eye.happy {
      border-radius: 50% 50% 22% 22% / 65% 65% 20% 20%;
      transform: scaleY(0.82) translateY(-6px);
    }
    .emo-eye.thinking {
      transform: scaleY(0.76) translateY(-10px);
    }
    .emo-eye.speaking {
      animation: speakBounce 0.32s infinite alternate ease-in-out;
    }
    @keyframes speakBounce {
      0% { transform: scale(1.0, 0.96); }
      100% { transform: scale(1.05, 1.06); }
    }

    .talk-hud { position: absolute; bottom: 28px; left: 24px; right: 24px; display: flex; flex-direction: column; align-items: center; gap: 10px; text-align: center; }
    .talk-status { font-size: 0.95rem; font-weight: 600; color: #38bdf8; letter-spacing: 0.3px; }
    .talk-subtitle { max-width: 680px; font-size: 0.92rem; color: #94a3b8; min-height: 22px; line-height: 1.45; }

    /* WEB EXPLORE VIEW (Clean Light Gallery UI) */
    #webView { display: none; flex-direction: column; height: 100vh; background: #f8fafc; color: #0f172a; overflow-y: auto; }
    .web-nav { background: #ffffff; padding: 14px 32px; border-bottom: 1px solid #e2e8f0; display: flex; align-items: center; justify-content: space-between; position: sticky; top: 0; z-index: 20; }
    .web-brand { display: flex; align-items: center; gap: 10px; }
    .web-brand h2 { font-size: 1.25rem; font-weight: 800; color: #0f172a; }
    .web-tabs { display: flex; gap: 8px; }
    .web-tab { padding: 7px 16px; border-radius: 8px; font-size: 0.9rem; font-weight: 600; color: #475569; cursor: pointer; border: none; background: transparent; }
    .web-tab.active { background: #f1f5f9; color: #0f172a; }
    .back-chat-btn { background: #0f172a; color: #f8fafc; border: none; padding: 8px 16px; border-radius: 9px; font-size: 0.85rem; font-weight: 600; cursor: pointer; display: flex; align-items: center; gap: 6px; }
    .back-chat-btn:hover { background: #1e293b; }

    /* ONLINE CONTENT */
    #onlineContent { max-width: 1200px; width: 100%; margin: 0 auto; padding: 28px 24px 48px; }
    .search-hero { max-width: 720px; margin: 0 auto 24px; }
    .search-bar-wrap { background: #ffffff; border: 1px solid #cbd5e1; border-radius: 16px; padding: 10px 16px; display: flex; align-items: center; gap: 12px; box-shadow: 0 4px 20px rgba(15, 23, 42, 0.06); }
    .search-bar-wrap:focus-within { border-color: #0284c7; box-shadow: 0 4px 20px rgba(2, 132, 199, 0.15); }
    .search-bar-wrap input { flex: 1; border: none; outline: none; font-size: 0.98rem; color: #0f172a; background: transparent; }
    .clear-input-btn { display: none; background: #f1f5f9; color: #475569; border: none; width: 26px; height: 26px; border-radius: 50%; font-size: 0.85rem; font-weight: 700; cursor: pointer; align-items: center; justify-content: center; transition: background 0.15s, color 0.15s; }
    .clear-input-btn:hover { background: #e2e8f0; color: #0f172a; }
    .search-go { background: #0f172a; color: #fff; border: none; padding: 8px 16px; border-radius: 10px; font-weight: 600; font-size: 0.85rem; cursor: pointer; }
    .chips { display: flex; flex-wrap: wrap; justify-content: center; gap: 8px; margin-top: 14px; }
    .chip { background: #ffffff; border: 1px solid #e2e8f0; color: #334155; padding: 6px 14px; border-radius: 999px; font-size: 0.82rem; font-weight: 500; cursor: pointer; transition: all 0.15s; }
    .chip:hover { border-color: #0284c7; color: #0284c7; background: #f0f9ff; }

    .results-meta { display: flex; align-items: center; justify-content: space-between; margin: 20px 0 16px; padding-bottom: 12px; border-bottom: 1px solid #e2e8f0; font-size: 0.88rem; color: #64748b; }
    .clear-results-btn { display: none; background: #ffffff; color: #475569; border: 1px solid #cbd5e1; padding: 5px 12px; border-radius: 8px; font-size: 0.82rem; font-weight: 600; cursor: pointer; align-items: center; gap: 5px; transition: all 0.15s; }
    .clear-results-btn:hover { border-color: #ef4444; color: #ef4444; background: #fef2f2; }
    .summary-card { background: #ffffff; border: 1px solid #e2e8f0; border-radius: 16px; padding: 20px 24px; margin-bottom: 24px; box-shadow: 0 2px 10px rgba(0,0,0,0.03); display: none; }
    .summary-header { display: flex; align-items: center; justify-content: space-between; margin-bottom: 8px; }
    .summary-header h3 { font-size: 1.1rem; color: #0f172a; margin: 0; }
    .close-summary-btn { background: #f1f5f9; border: none; color: #475569; padding: 4px 10px; border-radius: 8px; font-size: 0.8rem; font-weight: 600; cursor: pointer; }
    .close-summary-btn:hover { background: #fee2e2; color: #dc2626; }
    .summary-card p { font-size: 0.95rem; color: #334155; line-height: 1.6; }

    .gallery-grid { display: grid; grid-template-columns: repeat(auto-fill, minmax(260px, 1fr)); gap: 20px; }
    .card { position: relative; border-radius: 16px; overflow: hidden; height: 220px; background: #e2e8f0; box-shadow: 0 4px 12px rgba(0,0,0,0.06); cursor: pointer; transition: transform 0.2s; }
    .card:hover { transform: translateY(-3px); }
    .card img { width: 100%; height: 100%; object-fit: cover; display: block; }
    .card-overlay { position: absolute; inset: 0; background: linear-gradient(to top, rgba(15,23,42,0.85) 0%, rgba(15,23,42,0.15) 55%, transparent 100%); display: flex; flex-direction: column; justify-content: flex-end; padding: 16px; color: #fff; }
    .card-title { font-size: 0.98rem; font-weight: 700; margin-bottom: 4px; }
    .card-sub { display: flex; align-items: center; justify-content: space-between; font-size: 0.76rem; color: #cbd5e1; }
    .card-tag { background: rgba(255,255,255,0.2); backdrop-filter: blur(4px); padding: 3px 8px; border-radius: 6px; color: #fff; font-weight: 600; }

    /* OFFLINE FALLBACK SCREEN */
    #offlineScreen { display: none; flex: 1; flex-direction: column; align-items: center; justify-content: center; text-align: center; padding: 40px 24px; }
    .offline-logo-wrap { position: relative; width: 112px; height: 112px; margin-bottom: 22px; }
    .offline-badge { position: absolute; bottom: -2px; right: -2px; background: #ef4444; color: #fff; width: 34px; height: 34px; border-radius: 50%; display: flex; align-items: center; justify-content: center; font-weight: 800; font-size: 1rem; border: 3px solid #f8fafc; }
    .offline-text { max-width: 440px; font-size: 1.15rem; font-weight: 600; color: #334155; line-height: 1.6; margin-bottom: 24px; }
    .offline-actions { display: flex; gap: 12px; }
    .retry-btn { background: #e2e8f0; color: #0f172a; border: none; padding: 10px 20px; border-radius: 10px; font-weight: 600; cursor: pointer; }
    .retry-btn:hover { background: #cbd5e1; }

    /* LIQUID GLASS UI — layered translucent surfaces, soft highlights and depth */
    :root {
      --glass-bg: rgba(255,255,255,.075);
      --glass-bg-strong: rgba(255,255,255,.12);
      --glass-line: rgba(255,255,255,.18);
      --glass-shadow: 0 18px 55px rgba(0,0,0,.28), inset 0 1px 0 rgba(255,255,255,.13);
      --glass-blur: blur(22px) saturate(165%);
    }
    body {
      background:
        radial-gradient(ellipse at 12% 8%, rgba(14,165,233,.22), transparent 38%),
        radial-gradient(ellipse at 88% 82%, rgba(99,102,241,.22), transparent 42%),
        linear-gradient(135deg, #07111f 0%, #101b35 52%, #090f20 100%);
      background-attachment: fixed;
    }
    #chatView { position: relative; isolation: isolate; }
    #chatView::before, #chatView::after {
      content:""; position:fixed; z-index:-1; pointer-events:none; border-radius:50%;
      filter:blur(2px); opacity:.7;
    }
    #chatView::before { width:360px; height:360px; top:12%; left:-130px; background:radial-gradient(circle,rgba(34,211,238,.22),transparent 70%); }
    #chatView::after { width:420px; height:420px; right:-160px; bottom:4%; background:radial-gradient(circle,rgba(129,140,248,.2),transparent 70%); }
    #chatView header, #chatView footer {
      background:rgba(12,22,42,.58);
      border-color:rgba(255,255,255,.13);
      backdrop-filter:var(--glass-blur); -webkit-backdrop-filter:var(--glass-blur);
      box-shadow:0 8px 32px rgba(0,0,0,.16);
    }
    #chatView header { padding:16px 26px; }
    .brand h1 { text-shadow:0 0 22px rgba(56,189,248,.32); }
    .clear-chat-btn, .talk-btn, .web-btn, #sendBtn, .talk-exit-btn, .retry-btn {
      border-radius:14px; transition:transform .2s ease, box-shadow .2s ease, background .2s ease;
    }
    .clear-chat-btn {
      background:rgba(255,255,255,.065); color:#dbeafe;
      border:1px solid var(--glass-line); backdrop-filter:var(--glass-blur);
    }
    .talk-btn, .web-btn, #sendBtn {
      box-shadow:0 7px 24px rgba(34,211,238,.2), inset 0 1px 0 rgba(255,255,255,.35);
    }
    .talk-btn:hover, .web-btn:hover, #sendBtn:hover { transform:translateY(-2px); }
    #chat { scroll-behavior:smooth; padding:26px clamp(16px,4vw,42px); }
    .msg {
      border-radius:22px; padding:14px 18px; line-height:1.55;
      box-shadow:var(--glass-shadow);
      backdrop-filter:var(--glass-blur); -webkit-backdrop-filter:var(--glass-blur);
      animation:glassMessageIn .28s ease both;
    }
    @keyframes glassMessageIn { from {opacity:0; transform:translateY(8px) scale(.985)} to {opacity:1; transform:none} }
    .user {
      background:linear-gradient(135deg,rgba(37,99,235,.88),rgba(14,165,233,.72));
      border:1px solid rgba(147,197,253,.32); border-bottom-right-radius:7px;
    }
    .bot {
      background:linear-gradient(145deg,rgba(255,255,255,.105),rgba(148,163,184,.055));
      color:#f1f5f9; border:1px solid rgba(255,255,255,.16); border-bottom-left-radius:7px;
    }
    #prompt {
      background:rgba(255,255,255,.075); border:1px solid rgba(255,255,255,.2);
      border-radius:17px; padding:14px 18px; backdrop-filter:var(--glass-blur);
      box-shadow:inset 0 1px 0 rgba(255,255,255,.08);
    }
    #prompt:focus { border-color:rgba(56,189,248,.75); box-shadow:0 0 0 4px rgba(56,189,248,.11), inset 0 1px 0 rgba(255,255,255,.1); }
    #sendBtn { padding:0 25px; border-radius:16px; }
    .msg-del { opacity:.65; }
    .talk-top-bar, .talk-hud {
      padding:12px 16px; border:1px solid rgba(255,255,255,.12);
      border-radius:22px; background:rgba(255,255,255,.055);
      backdrop-filter:var(--glass-blur); -webkit-backdrop-filter:var(--glass-blur);
      box-shadow:var(--glass-shadow);
    }
    .talk-top-bar { top:18px; left:18px; right:18px; }
    .talk-hud { left:clamp(16px,5vw,64px); right:clamp(16px,5vw,64px); bottom:22px; }
    .talk-exit-btn, .talk-badge { border-radius:999px; }
    #webView { background:linear-gradient(145deg,#eaf4ff,#f8fafc 48%,#e9edff); }
    .web-nav {
      background:rgba(255,255,255,.66); border-color:rgba(255,255,255,.72);
      backdrop-filter:blur(24px) saturate(160%); -webkit-backdrop-filter:blur(24px) saturate(160%);
      box-shadow:0 8px 30px rgba(15,23,42,.07);
    }
    .web-tab, .retry-btn {
      border-radius:999px; border:1px solid rgba(255,255,255,.75);
      box-shadow:0 5px 18px rgba(15,23,42,.07), inset 0 1px 0 rgba(255,255,255,.8);
    }
    @media (max-width:600px) {
      #chatView header { padding:12px 14px; gap:8px; }
      .header-right { gap:6px; }
      .header-right span { display:none; }
      .clear-chat-btn, .talk-btn, .web-btn { padding:8px 10px; font-size:.78rem; }
      #chat { padding:18px 12px; }
      .msg { max-width:90%; border-radius:18px; }
      #chatView footer { padding:11px 12px; gap:8px; }
      #prompt { min-width:0; padding:12px 13px; }
      #sendBtn { padding:0 16px; }
      .talk-top-bar { left:12px; right:12px; top:12px; }
      .talk-hud { left:12px; right:12px; bottom:12px; }
      .web-nav { padding:12px 16px; flex-wrap:wrap; gap:10px; }
    }
    @media (prefers-reduced-motion:reduce) {
      *, *::before, *::after { animation-duration:.01ms !important; transition-duration:.01ms !important; scroll-behavior:auto !important; }
    }
    @supports not ((backdrop-filter: blur(1px)) or (-webkit-backdrop-filter: blur(1px))) {
      #chatView header, #chatView footer, .msg, #prompt, .talk-top-bar, .talk-hud { background-color:rgba(15,23,42,.94); }
    }

    /* LIQUID GLASS MAX — animated aurora, refractive highlights and floating depth */
    :root {
      --lg-cyan: 34, 211, 238;
      --lg-blue: 96, 165, 250;
      --lg-violet: 167, 139, 250;
      --lg-pink: 244, 114, 182;
      --lg-pointer-x: 50%;
      --lg-pointer-y: 50%;
      --lg-ease: cubic-bezier(.2,.8,.2,1);
    }
    html { color-scheme: dark; }
    body {
      isolation: isolate;
      background:
        radial-gradient(700px circle at var(--lg-pointer-x) var(--lg-pointer-y), rgba(var(--lg-cyan),.13), transparent 42%),
        radial-gradient(ellipse at 14% 18%, rgba(var(--lg-blue),.2), transparent 42%),
        radial-gradient(ellipse at 85% 78%, rgba(var(--lg-violet),.22), transparent 44%),
        linear-gradient(135deg,#050b18 0%,#101a34 48%,#090d20 100%);
      background-size: auto, 150% 150%, 150% 150%, 200% 200%;
      animation: liquidBackdrop 22s ease-in-out infinite alternate;
    }
    @keyframes liquidBackdrop {
      0% { background-position: 0 0, 0% 20%, 100% 80%, 0% 50%; }
      100% { background-position: 100% 100%, 100% 80%, 0% 20%, 100% 50%; }
    }
    body::before, body::after {
      content: ""; position: fixed; z-index: -1; pointer-events: none;
      width: min(48vw,560px); aspect-ratio: 1; border-radius: 42% 58% 63% 37% / 44% 40% 60% 56%;
      filter: blur(44px); opacity: .28; mix-blend-mode: screen;
      animation: liquidBlob 18s ease-in-out infinite alternate;
    }
    body::before {
      left: -13vw; top: 12vh;
      background: radial-gradient(circle at 35% 35%,rgba(var(--lg-cyan),.9),rgba(var(--lg-blue),.22) 48%,transparent 72%);
    }
    body::after {
      right: -14vw; bottom: -8vh;
      background: radial-gradient(circle at 55% 45%,rgba(var(--lg-violet),.9),rgba(var(--lg-pink),.2) 48%,transparent 72%);
      animation-delay: -8s; animation-direction: alternate-reverse;
    }
    @keyframes liquidBlob {
      0% { transform: translate3d(0,0,0) rotate(0deg) scale(.9); border-radius:42% 58% 63% 37% / 44% 40% 60% 56%; }
      50% { transform: translate3d(7vw,5vh,0) rotate(130deg) scale(1.12); border-radius:58% 42% 38% 62% / 54% 62% 38% 46%; }
      100% { transform: translate3d(-3vw,9vh,0) rotate(260deg) scale(1.02); border-radius:35% 65% 55% 45% / 62% 38% 56% 44%; }
    }
    #chatView header, #chatView footer, .talk-top-bar, .talk-hud, .web-nav,
    .search-bar-wrap, .summary-card, .card, .offline-logo-wrap {
      position: relative;
      overflow: hidden;
      border: 1px solid rgba(255,255,255,.2);
      background: linear-gradient(135deg,rgba(255,255,255,.14),rgba(255,255,255,.035) 48%,rgba(255,255,255,.075));
      backdrop-filter: blur(30px) saturate(190%) contrast(108%);
      -webkit-backdrop-filter: blur(30px) saturate(190%) contrast(108%);
      box-shadow: 0 22px 65px rgba(0,0,0,.24), inset 0 1px 0 rgba(255,255,255,.3), inset 0 -1px 0 rgba(255,255,255,.06);
    }
    #chatView header::after, #chatView footer::after, .talk-top-bar::after, .talk-hud::after,
    .web-nav::after, .search-bar-wrap::after, .summary-card::after, .card::after {
      content: ""; position: absolute; inset: 0; pointer-events: none; border-radius: inherit;
      background: linear-gradient(115deg,transparent 12%,rgba(255,255,255,.13) 26%,transparent 39%,transparent 68%,rgba(255,255,255,.055) 78%,transparent 90%);
      background-size: 220% 100%; animation: glassShimmer 11s ease-in-out infinite;
      opacity: .72;
    }
    @keyframes glassShimmer {
      0%,12% { background-position: 160% 0; }
      58%,100% { background-position: -80% 0; }
    }
    .msg {
      position: relative; overflow: hidden;
      backdrop-filter: blur(28px) saturate(190%) contrast(108%);
      -webkit-backdrop-filter: blur(28px) saturate(190%) contrast(108%);
      box-shadow: 0 16px 44px rgba(0,0,0,.2), inset 0 1px 0 rgba(255,255,255,.25), inset 0 -1px 0 rgba(255,255,255,.06);
      transition: transform .35s var(--lg-ease), box-shadow .35s var(--lg-ease), border-color .35s ease;
    }
    .msg::before {
      content:""; position:absolute; inset:0; pointer-events:none; border-radius:inherit;
      background: radial-gradient(360px circle at var(--lg-pointer-x) var(--lg-pointer-y),rgba(255,255,255,.17),transparent 48%);
      opacity:.8;
    }
    .user { background:linear-gradient(135deg,rgba(59,130,246,.62),rgba(34,211,238,.28)); border:1px solid rgba(186,230,253,.38); }
    .bot { background:linear-gradient(145deg,rgba(255,255,255,.14),rgba(148,163,184,.045)); border:1px solid rgba(255,255,255,.2); }
    .msg:hover { transform:translateY(-2px); box-shadow:0 22px 54px rgba(0,0,0,.28),inset 0 1px 0 rgba(255,255,255,.32); }
    .clear-chat-btn, .talk-btn, .web-btn, #sendBtn, .talk-exit-btn, .back-chat-btn,
    .web-tab, .chip, .search-go, .retry-btn, .clear-input-btn, .clear-results-btn, .close-summary-btn {
      position:relative; overflow:hidden; isolation:isolate;
      border:1px solid rgba(255,255,255,.22);
      backdrop-filter:blur(22px) saturate(180%);
      -webkit-backdrop-filter:blur(22px) saturate(180%);
      box-shadow:0 10px 28px rgba(0,0,0,.16),inset 0 1px 0 rgba(255,255,255,.3);
      transition:transform .28s var(--lg-ease),box-shadow .28s ease,background .28s ease,border-color .28s ease;
    }
    .clear-chat-btn:hover, .talk-btn:hover, .web-btn:hover, #sendBtn:hover,
    .talk-exit-btn:hover, .back-chat-btn:hover, .web-tab:hover, .chip:hover {
      transform:translateY(-3px) scale(1.025);
      box-shadow:0 16px 36px rgba(34,211,238,.2),inset 0 1px 0 rgba(255,255,255,.42);
      border-color:rgba(255,255,255,.42);
    }
    .clear-chat-btn:active, .talk-btn:active, .web-btn:active, #sendBtn:active,
    .talk-exit-btn:active, .back-chat-btn:active { transform:translateY(0) scale(.97); }
    #prompt, .search-bar-wrap input {
      backdrop-filter:blur(26px) saturate(180%);
      -webkit-backdrop-filter:blur(26px) saturate(180%);
    }
    #prompt { background:rgba(255,255,255,.09); border:1px solid rgba(255,255,255,.24); box-shadow:inset 0 2px 8px rgba(0,0,0,.13),inset 0 1px 0 rgba(255,255,255,.18),0 8px 28px rgba(0,0,0,.12); }
    #prompt:focus { border-color:rgba(103,232,249,.75); box-shadow:0 0 0 4px rgba(34,211,238,.12),inset 0 1px 0 rgba(255,255,255,.22),0 12px 34px rgba(34,211,238,.12); }
    #chat { perspective:1000px; }
    .brand svg, .web-brand svg { filter:drop-shadow(0 0 12px rgba(34,211,238,.48)); }
    .brand h1, .web-brand h2 { text-shadow:0 0 24px rgba(56,189,248,.42); }
    #webView {
      background:
        radial-gradient(ellipse at 15% 5%,rgba(34,211,238,.18),transparent 38%),
        radial-gradient(ellipse at 88% 75%,rgba(139,92,246,.2),transparent 42%),
        linear-gradient(135deg,#091426,#14213b 55%,#10152b);
      color:#f8fafc;
    }
    .web-nav { background:rgba(14,25,46,.58); border-color:rgba(255,255,255,.2); }
    .web-brand h2 { color:#e0f2fe; }
    .web-tab { color:#dbeafe; background:rgba(255,255,255,.07); border-color:rgba(255,255,255,.16); }
    .web-tab.active { color:#fff; background:rgba(125,211,252,.2); border-color:rgba(125,211,252,.42); }
    .back-chat-btn, .search-go { color:#f8fafc; background:linear-gradient(135deg,rgba(59,130,246,.65),rgba(34,211,238,.35)); }
    .search-bar-wrap { background:rgba(255,255,255,.09); border-color:rgba(255,255,255,.2); }
    .search-bar-wrap input { color:#f8fafc; }
    .search-bar-wrap input::placeholder { color:#a5b4c8; }
    .chip { color:#e0f2fe; background:rgba(255,255,255,.075); border-color:rgba(255,255,255,.17); }
    .chip:hover { color:#fff; background:rgba(34,211,238,.16); }
    .results-meta { color:#cbd5e1; border-color:rgba(255,255,255,.14); }
    .summary-card { color:#e2e8f0; background:rgba(255,255,255,.09); }
    .summary-header h3, .summary-card p { color:#e2e8f0; }
    .card { background:rgba(255,255,255,.08); border-color:rgba(255,255,255,.2); }
    .card:hover { transform:translateY(-7px) scale(1.015); box-shadow:0 24px 55px rgba(0,0,0,.3); }
    .card-overlay { background:linear-gradient(to top,rgba(4,10,24,.88),rgba(4,10,24,.08) 68%,transparent); }
    .offline-text { color:#e2e8f0; }
    .offline-badge { border-color:rgba(255,255,255,.3); }
    .talkView, #talkView { background:radial-gradient(ellipse at center,rgba(14,165,233,.12),transparent 56%),#050916; }
    .emo-eye {
      border:1px solid rgba(255,255,255,.55);
      background:radial-gradient(circle at 32% 25%,#fff 0%,#a5f3fc 8%,#67e8f9 28%,#22d3ee 62%,#0e7490 100%);
      box-shadow:inset 0 5px 18px rgba(255,255,255,.62),inset 0 -18px 30px rgba(8,47,73,.38),0 0 45px rgba(34,211,238,.48),0 0 110px rgba(59,130,246,.2);
      filter:drop-shadow(0 0 18px rgba(34,211,238,.3));
    }
    .emo-eye.listening { box-shadow:inset 0 5px 18px rgba(255,255,255,.68),0 0 65px rgba(71,245,255,.78),0 0 140px rgba(25,230,255,.34); }
    .talk-status { text-shadow:0 0 18px rgba(56,189,248,.45); }
    ::selection { background:rgba(34,211,238,.35); color:#fff; }
    ::-webkit-scrollbar { width:10px; }
    ::-webkit-scrollbar-track { background:rgba(255,255,255,.025); }
    ::-webkit-scrollbar-thumb { background:linear-gradient(180deg,rgba(103,232,249,.5),rgba(167,139,250,.5)); border:2px solid transparent; background-clip:padding-box; border-radius:99px; }
    @media (max-width:600px) {
      body::before, body::after { width:78vw; filter:blur(34px); opacity:.2; }
      #chatView header, #chatView footer { backdrop-filter:blur(24px) saturate(175%); }
      .web-nav { gap:12px; }
      .web-tabs { flex-wrap:wrap; }
      .web-tab { padding:7px 11px; }
    }
    @media (prefers-reduced-motion:reduce) {
      body, body::before, body::after, #chatView header::after, #chatView footer::after,
      .talk-top-bar::after, .talk-hud::after, .web-nav::after { animation:none !important; }
      .msg, .card, button { transition:none !important; }
    }


    /* Talk Mode corner controls — pinned independently to opposite corners */
    #talkView .talk-top-bar {
      position: fixed;
      top: max(18px, env(safe-area-inset-top));
      left: max(18px, env(safe-area-inset-left));
      right: max(18px, env(safe-area-inset-right));
      width: auto;
      display: contents;
      pointer-events: none;
      z-index: 50;
    }
    #talkView .talk-exit-btn {
      position: fixed;
      top: max(22px, env(safe-area-inset-top));
      left: max(22px, env(safe-area-inset-left));
      display: inline-flex;
      align-items: center;
      gap: 9px;
      min-height: 46px;
      padding: 0 17px 0 13px;
      border-radius: 16px;
      color: rgba(245,250,255,.96);
      background: linear-gradient(135deg,rgba(255,255,255,.2),rgba(255,255,255,.055));
      border: 1px solid rgba(255,255,255,.27);
      box-shadow: 0 12px 34px rgba(0,0,0,.24),inset 0 1px 0 rgba(255,255,255,.38),inset 0 -1px 0 rgba(255,255,255,.08);
      pointer-events: auto;
      z-index: 51;
    }
    #talkView .talk-exit-btn::before {
      content:""; position:absolute; inset:1px; border-radius:inherit; pointer-events:none;
      background:linear-gradient(110deg,rgba(255,255,255,.16),transparent 42%,rgba(34,211,238,.08));
      opacity:.9;
    }
    #talkView .talk-exit-btn .corner-btn-icon {
      display:grid; place-items:center; width:25px; height:25px; border-radius:9px;
      color:#d9fbff; font-size:19px; line-height:1;
      background:rgba(125,211,252,.16); border:1px solid rgba(186,230,253,.24);
      box-shadow:inset 0 1px 0 rgba(255,255,255,.3),0 0 18px rgba(34,211,238,.15);
    }
    #talkView .talk-badge {
      position:fixed;
      top:max(22px, env(safe-area-inset-top));
      right:max(22px, env(safe-area-inset-right));
      display:flex;
      align-items:center;
      gap:10px;
      min-height:46px;
      padding:6px 15px 6px 13px;
      border-radius:16px;
      color:#ecfeff;
      background:linear-gradient(135deg,rgba(34,211,238,.2),rgba(255,255,255,.065));
      border:1px solid rgba(165,243,252,.3);
      box-shadow:0 12px 34px rgba(0,0,0,.24),inset 0 1px 0 rgba(255,255,255,.34),0 0 28px rgba(34,211,238,.1);
      backdrop-filter:blur(28px) saturate(190%);
      -webkit-backdrop-filter:blur(28px) saturate(190%);
      z-index:51;
      pointer-events:none;
    }
    #wakeBadgeText { display:flex; flex-direction:column; gap:1px; line-height:1.1; }
    #wakeBadgeText .wake-label { font-size:.64rem; letter-spacing:.16em; font-weight:800; color:#a5f3fc; }
    #wakeBadgeText .wake-command { font-size:.78rem; font-weight:650; color:#f0fdff; }
    #talkView .talk-badge .mic-dot { flex:0 0 8px; }
    @media (max-width:520px) {
      #talkView .talk-exit-btn { top:max(12px, env(safe-area-inset-top)); left:max(12px, env(safe-area-inset-left)); min-height:42px; padding:0 12px 0 9px; font-size:.78rem; }
      #talkView .talk-badge { top:max(12px, env(safe-area-inset-top)); right:max(12px, env(safe-area-inset-right)); min-height:42px; padding:5px 10px; gap:7px; }
      #wakeBadgeText .wake-label { font-size:.56rem; }
      #wakeBadgeText .wake-command { font-size:.68rem; }
    }

  </style>
</head>
<body>

  <!-- VIEW 1: GLITZ OFFLINE CHAT -->
  <div id="chatView">
    <header>
      <div class="brand">
        <svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 128 128">
          <circle cx="64" cy="64" r="58" fill="#0f172a" stroke="#38bdf8" stroke-width="8"/>
          <text x="64" y="86" font-family="Segoe UI, sans-serif" font-size="70" font-weight="bold" fill="#38bdf8" text-anchor="middle">G</text>
          <polygon points="96,14 101,27 114,32 101,37 96,50 91,37 78,32 91,27" fill="#facc15"/>
        </svg>
        <h1>Glitz</h1>
      </div>
      <div class="header-right">
        <button class="clear-chat-btn" onclick="clearChatHistory()" title="Clear all chat messages">Clear Chat</button>
        <button class="talk-btn" onclick="openTalkMode()">
          <svg xmlns="http://www.w3.org/2000/svg" width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.4" stroke-linecap="round" stroke-linejoin="round"><path d="M12 1a3 3 0 0 0-3 3v8a3 3 0 0 0 6 0V4a3 3 0 0 0-3-3z"/><path d="M19 10v2a7 7 0 0 1-14 0v-2"/><line x1="12" y1="19" x2="12" y2="23"/><line x1="8" y1="23" x2="16" y2="23"/></svg>
          Talk Mode
        </button>
        <button class="web-btn" onclick="openWebInterface()">
          <svg xmlns="http://www.w3.org/2000/svg" width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.3" stroke-linecap="round" stroke-linejoin="round"><circle cx="12" cy="12" r="10"/><line x1="2" y1="12" x2="22" y2="12"/><path d="M12 2a15.3 15.3 0 0 1 4 10 15.3 15.3 0 0 1-4 10 15.3 15.3 0 0 1-4-10 15.3 15.3 0 0 1 4-10z"/></svg>
          Search the Web
        </button>
        <span>Offline AI &bull; Grade 7 Edition</span>
      </div>
    </header>
    <div id="chat">
      <div class="msg bot">Hi! I'm Glitz. Ask me anything offline, click "Talk Mode" and say "Hey Glitz", or click "Search the Web" to explore online!</div>
    </div>
    <footer>
      <input id="prompt" type="text" placeholder="Type a message and press Enter..." autocomplete="off" autofocus />
      <button id="sendBtn" onclick="sendMessage()">Send</button>
    </footer>
  </div>

  <!-- VIEW 2: GLITZ TALK MODE (EMO EYES + HEY GLITZ WAKE WORD) -->
  <div id="talkView">
    <div class="talk-top-bar">
      <button class="talk-exit-btn" onclick="closeTalkMode()" aria-label="Back to menu"><span class="corner-btn-icon" aria-hidden="true"><svg viewBox="0 0 24 24" width="17" height="17" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="m3 10 9-7 9 7"/><path d="M5 9v12h14V9"/><path d="M9 21v-7h6v7"/></svg></span><span>Back to Menu</span></button>
      <div class="talk-badge">
        <span id="micDot" class="mic-dot"></span>
        <span id="wakeBadgeText"><span class="wake-label">WAKE GLITZ</span><span class="wake-command">Say "Hey Glitz"</span></span>
      </div>
    </div>

    <div id="eyesStage" class="eyes-stage">
      <div id="leftEye" class="emo-eye"></div>
      <div id="rightEye" class="emo-eye"></div>
    </div>

    <div class="talk-hud">
      <div id="talkStatus" class="talk-status">Say "Hey Glitz" followed by your question...</div>
      <div id="talkSubtitle" class="talk-subtitle"></div>
    </div>
  </div>

  <!-- VIEW 3: GLITZ WEB EXPLORE INTERFACE -->
  <div id="webView">
    <nav class="web-nav">
      <div class="web-brand">
        <svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 128 128" width="32" height="32">
          <circle cx="64" cy="64" r="58" fill="#0f172a" stroke="#38bdf8" stroke-width="8"/>
          <text x="64" y="86" font-family="Segoe UI, sans-serif" font-size="70" font-weight="bold" fill="#38bdf8" text-anchor="middle">G</text>
          <polygon points="96,14 101,27 114,32 101,37 96,50 91,37 78,32 91,27" fill="#facc15"/>
        </svg>
        <h2>Glitz</h2>
      </div>
      <div class="web-tabs">
        <button class="web-tab active" onclick="setTab(this, 'Explore')">Explore</button>
        <button class="web-tab" onclick="setTab(this, 'Visuals')">Visuals</button>
        <button class="web-tab" onclick="setTab(this, 'Collections')">Collections</button>
        <button class="web-tab" onclick="setTab(this, 'Trending')">Trending</button>
      </div>
      <button class="back-chat-btn" onclick="closeWebInterface()">&larr; Back to Chat</button>
    </nav>

    <!-- OFFLINE LOGO & MESSAGE -->
    <div id="offlineScreen">
      <div class="offline-logo-wrap">
        <svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 128 128" width="112" height="112">
          <circle cx="64" cy="64" r="58" fill="#0f172a" stroke="#38bdf8" stroke-width="8"/>
          <text x="64" y="86" font-family="Segoe UI, sans-serif" font-size="70" font-weight="bold" fill="#38bdf8" text-anchor="middle">G</text>
          <polygon points="96,14 101,27 114,32 101,37 96,50 91,37 78,32 91,27" fill="#facc15"/>
        </svg>
        <div class="offline-badge">!</div>
      </div>
      <p class="offline-text">sry, but it looks like You aren't connected to the internet, you can work offline only in chat</p>
      <div class="offline-actions">
        <button class="retry-btn" onclick="openWebInterface()">Retry Connection</button>
        <button class="back-chat-btn" onclick="closeWebInterface()">Go to Offline Chat</button>
      </div>
    </div>

    <!-- ONLINE EXPLORE GALLERY -->
    <div id="onlineContent">
      <div class="search-hero">
        <div class="search-bar-wrap">
          <svg xmlns="http://www.w3.org/2000/svg" width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="#64748b" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round"><circle cx="11" cy="11" r="8"/><line x1="21" y1="21" x2="16.65" y2="16.65"/></svg>
          <input id="webSearchInput" type="text" placeholder="Search across web knowledge, visuals, space, science, and art..." oninput="toggleClearInput()" />
          <button id="clearInputBtn" class="clear-input-btn" onclick="resetWebSearch()" title="Clear search">&#10005;</button>
          <button class="search-go" onclick="runWebSearch()">Search</button>
        </div>
        <div class="chips">
          <button class="chip" onclick="quickTopic('Space Exploration')">Space Exploration</button>
          <button class="chip" onclick="quickTopic('Modern Architecture')">Modern Architecture</button>
          <button class="chip" onclick="quickTopic('Artificial Intelligence')">Artificial Intelligence</button>
          <button class="chip" onclick="quickTopic('Nature & Landscapes')">Nature &amp; Landscapes</button>
          <button class="chip" onclick="quickTopic('Robotics')">Robotics</button>
          <button class="chip" onclick="quickTopic('Quantum Physics')">Quantum Physics</button>
        </div>
      </div>

      <div id="summaryCard" class="summary-card">
        <div class="summary-header">
          <h3 id="summaryTitle">Web Result</h3>
          <button class="close-summary-btn" onclick="resetWebSearch()">&#10005; Remove Result</button>
        </div>
        <p id="summaryBody"></p>
      </div>

      <div class="results-meta">
        <span id="resultsLabel">Showing curated visual collections</span>
        <div style="display:flex; align-items:center; gap:12px;">
          <button id="clearResultsBtn" class="clear-results-btn" onclick="resetWebSearch()">&#10005; Clear Search</button>
          <span>Glitz Web Explorer</span>
        </div>
      </div>

      <div id="galleryGrid" class="gallery-grid"></div>
    </div>
  </div>

  <script>
    const chatView = document.getElementById("chatView");
    const talkView = document.getElementById("talkView");
    const webView = document.getElementById("webView");

    const offlineScreen = document.getElementById("offlineScreen");
    const onlineContent = document.getElementById("onlineContent");
    const webSearchInput = document.getElementById("webSearchInput");
    const clearInputBtn = document.getElementById("clearInputBtn");
    const clearResultsBtn = document.getElementById("clearResultsBtn");
    const galleryGrid = document.getElementById("galleryGrid");
    const summaryCard = document.getElementById("summaryCard");
    const summaryTitle = document.getElementById("summaryTitle");
    const summaryBody = document.getElementById("summaryBody");
    const resultsLabel = document.getElementById("resultsLabel");

    const chatBox = document.getElementById("chat");
    const input = document.getElementById("prompt");
    const sendBtn = document.getElementById("sendBtn");
    const apiUrl = "http://" + "localhost:11434/api/chat";
    let history = [];

    // ================= TALK MODE & EMO EYES ENGINE =================
    const eyesStage = document.getElementById("eyesStage");
    const leftEye = document.getElementById("leftEye");
    const rightEye = document.getElementById("rightEye");
    const talkStatus = document.getElementById("talkStatus");
    const talkSubtitle = document.getElementById("talkSubtitle");
    const micDot = document.getElementById("micDot");

    let talkActive = false;
    let recognition = null;
    let blinkTimer = null;
    let wanderTimer = null;
    let isProcessingVoice = false;

    function setEyeState(state) {
      leftEye.className = "emo-eye";
      rightEye.className = "emo-eye";
      if (state) {
        leftEye.classList.add(state);
        rightEye.classList.add(state);
      }
    }

    function moveEyes(x, y) {
      eyesStage.style.transform = `translate(${x}px, ${y}px)`;
    }

    function startEyeAnimations() {
      stopEyeAnimations();
      blinkTimer = setInterval(() => {
        if (!talkActive) return;
        leftEye.classList.add("blink");
        rightEye.classList.add("blink");
        setTimeout(() => {
          leftEye.classList.remove("blink");
          rightEye.classList.remove("blink");
        }, 150);
      }, 3400);

      wanderTimer = setInterval(() => {
        if (!talkActive || isProcessingVoice) return;
        const rx = Math.round((Math.random() - 0.5) * 34);
        const ry = Math.round((Math.random() - 0.5) * 20);
        moveEyes(rx, ry);
      }, 2100);
    }

    function stopEyeAnimations() {
      if (blinkTimer) clearInterval(blinkTimer);
      if (wanderTimer) clearInterval(wanderTimer);
      moveEyes(0, 0);
      setEyeState("");
    }

    function detectEmotionFromText(text) {
      const t = text.toLowerCase();
      if (t.includes("!") || t.includes(":d") || t.includes("haha") || t.includes("great") || t.includes("awesome") || t.includes("welcome") || t.includes("glad")) {
        return "happy";
      }
      if (t.includes("?") || t.includes("hmm") || t.includes("secret") || t.includes("think")) {
        return "thinking";
      }
      return "speaking";
    }

    function speakText(text) {
      return new Promise((resolve) => {
        if (!("speechSynthesis" in window)) {
          resolve();
          return;
        }
        window.speechSynthesis.cancel();
        const utter = new SpeechSynthesisUtterance(text);
        utter.rate = 1.04;
        utter.pitch = 1.12;

        const expr = detectEmotionFromText(text);
        setEyeState(expr);

        const bounceInterval = setInterval(() => {
          const rx = Math.round((Math.random() - 0.5) * 22);
          const ry = Math.round((Math.random() - 0.5) * 14);
          moveEyes(rx, ry);
        }, 380);

        utter.onend = () => {
          clearInterval(bounceInterval);
          moveEyes(0, 0);
          setEyeState("");
          resolve();
        };
        utter.onerror = () => {
          clearInterval(bounceInterval);
          moveEyes(0, 0);
          setEyeState("");
          resolve();
        };

        window.speechSynthesis.speak(utter);
      });
    }

    async function handleVoiceQuestion(question) {
      isProcessingVoice = true;
      micDot.classList.remove("listening");
      setEyeState("thinking");
      moveEyes(16, -12);
      talkStatus.textContent = "Glitz is thinking...";
      talkSubtitle.textContent = "You: " + question;

      history.push({ role: "user", content: question });
      if (history.length > 6) history = history.slice(-6);

      try {
        const res = await fetch(apiUrl, {
          method: "POST",
          headers: { "Content-Type": "application/json" },
          body: JSON.stringify({
            model: "glitz",
            messages: history,
            think: false,
            keep_alive: -1,
            stream: false
          })
        });

        if (!res.ok) throw new Error("HTTP " + res.status);
        const data = await res.json();
        const reply = (data.message && data.message.content) ? data.message.content.trim() : "I didn't catch that!";
        history.push({ role: "assistant", content: reply });

        talkStatus.textContent = "Glitz is speaking...";
        talkSubtitle.textContent = reply;
        await speakText(reply);
      } catch (err) {
        talkStatus.textContent = "Connection error with Glitz";
        talkSubtitle.textContent = err.message;
        setEyeState("");
      }

      isProcessingVoice = false;
      if (talkActive) {
        talkStatus.textContent = 'Say "Hey Glitz" followed by your question...';
        startSpeechRecognition();
      }
    }

    function startSpeechRecognition() {
      const SpeechRec = window.SpeechRecognition || window.webkitSpeechRecognition;
      if (!SpeechRec) {
        talkStatus.textContent = "Microphone speech recognition is not supported in this browser.";
        return;
      }

      if (recognition) {
        try { recognition.abort(); } catch (e) {}
      }

      recognition = new SpeechRec();
      recognition.lang = "en-US";
      recognition.continuous = true;
      recognition.interimResults = true;

      let awaitingCommandOnly = false;

      recognition.onstart = () => {
        if (!isProcessingVoice) {
          micDot.classList.add("listening");
          talkStatus.textContent = 'Listening for "Hey Glitz"...';
        }
      };

      recognition.onresult = (event) => {
        if (isProcessingVoice || !talkActive) return;

        let finalTranscript = "";
        let interimTranscript = "";

        for (let i = event.resultIndex; i < event.results.length; i++) {
          const piece = event.results[i][0].transcript;
          if (event.results[i].isFinal) {
            finalTranscript += piece;
          } else {
            interimTranscript += piece;
          }
        }

        const combined = (finalTranscript || interimTranscript).trim();
        if (!combined) return;

        // Match "Hey Glitz" (including common speech-to-text variants like "hey blitz", "hey glits", "hey glitz")
        const wakeRegex = /\b(?:hey|hi|ok|okay)\s+(?:glitz|glits|blitz|glitch|glis)\b[,:\s]*/i;

        if (wakeRegex.test(combined)) {
          setEyeState("listening");
          moveEyes(0, 0);
          const afterWake = combined.replace(wakeRegex, "").trim();

          if (afterWake.length > 0) {
            talkStatus.textContent = "Heard you! Listening...";
            talkSubtitle.textContent = afterWake;
            if (finalTranscript) {
              try { recognition.stop(); } catch (e) {}
              handleVoiceQuestion(afterWake);
            }
          } else {
            talkStatus.textContent = "Yes? Ask your question now...";
            talkSubtitle.textContent = "";
            if (finalTranscript) {
              awaitingCommandOnly = true;
            }
          }
        } else if (awaitingCommandOnly) {
          setEyeState("listening");
          talkSubtitle.textContent = combined;
          if (finalTranscript) {
            awaitingCommandOnly = false;
            try { recognition.stop(); } catch (e) {}
            handleVoiceQuestion(finalTranscript.trim());
          }
        }
      };

      recognition.onerror = (event) => {
        if (event.error === "not-allowed") {
          talkStatus.textContent = "Microphone access blocked. Please allow mic permissions in Edge.";
          micDot.classList.remove("listening");
        }
      };

      recognition.onend = () => {
        if (talkActive && !isProcessingVoice) {
          setTimeout(() => {
            if (talkActive && !isProcessingVoice) {
              try { recognition.start(); } catch (e) {}
            }
          }, 250);
        }
      };

      try {
        recognition.start();
      } catch (e) {}
    }

    function openTalkMode() {
      chatView.style.display = "none";
      webView.style.display = "none";
      talkView.style.display = "flex";
      talkActive = true;
      talkSubtitle.textContent = "";
      talkStatus.textContent = 'Requesting mic access... Say "Hey Glitz"';
      startEyeAnimations();
      startSpeechRecognition();
    }

    function closeTalkMode() {
      talkActive = false;
      isProcessingVoice = false;
      if ("speechSynthesis" in window) window.speechSynthesis.cancel();
      if (recognition) {
        try { recognition.abort(); } catch (e) {}
      }
      stopEyeAnimations();
      micDot.classList.remove("listening");
      talkView.style.display = "none";
      chatView.style.display = "flex";
      input.focus();
    }

    // ================= WEB EXPLORER =================
    const defaultCards = [
      { title: "Modern Scandinavian Architecture", author: "Glitz Curated", tag: "Architecture", img: "https://images.unsplash.com/photo-1600585154340-be6161a56a0c?auto=format&fit=crop&w=600&q=80" },
      { title: "Aerial Coastal Resort", author: "Glitz Curated", tag: "Landscape", img: "https://images.unsplash.com/photo-1507525428034-b723cf961d3e?auto=format&fit=crop&w=600&q=80" },
      { title: "Minimalist Ceramic Art", author: "Glitz Curated", tag: "Art", img: "https://images.unsplash.com/photo-1578749556568-bc2c40e68b61?auto=format&fit=crop&w=600&q=80" },
      { title: "Botanical Greenhouse", author: "Glitz Curated", tag: "Nature", img: "https://images.unsplash.com/photo-1466692476868-aef1dfb1e735?auto=format&fit=crop&w=600&q=80" },
      { title: "Contemporary Concrete Design", author: "Glitz Curated", tag: "Urban", img: "https://images.unsplash.com/photo-1513694203232-719a280e022f?auto=format&fit=crop&w=600&q=80" },
      { title: "Golden Desert Dunes", author: "Glitz Curated", tag: "Nature", img: "https://images.unsplash.com/photo-1509316785289-025f5b846b35?auto=format&fit=crop&w=600&q=80" },
      { title: "Deep Space Nebula", author: "Glitz Curated", tag: "Space", img: "https://images.unsplash.com/photo-1462331940025-496dfbfc7564?auto=format&fit=crop&w=600&q=80" },
      { title: "Future Glass Pavilion", author: "Glitz Curated", tag: "Design", img: "https://images.unsplash.com/photo-1512917774080-9991f1c4c750?auto=format&fit=crop&w=600&q=80" }
    ];

    function renderCards(items) {
      galleryGrid.innerHTML = items.map(item => `
        <div class="card" onclick="quickTopic('${item.title.replace(/'/g, "\\'")}')">
          <img src="${item.img}" alt="${item.title}" loading="lazy" />
          <div class="card-overlay">
            <div class="card-title">${item.title}</div>
            <div class="card-sub">
              <span>By ${item.author}</span>
              <span class="card-tag">${item.tag}</span>
            </div>
          </div>
        </div>
      `).join("");
    }

    function toggleClearInput() {
      clearInputBtn.style.display = webSearchInput.value.trim().length > 0 ? "flex" : "none";
    }

    function resetWebSearch() {
      webSearchInput.value = "";
      clearInputBtn.style.display = "none";
      clearResultsBtn.style.display = "none";
      summaryCard.style.display = "none";
      summaryBody.textContent = "";
      resultsLabel.textContent = "Showing curated visual collections";
      renderCards(defaultCards);
      webSearchInput.focus();
    }

    async function openWebInterface() {
      chatView.style.display = "none";
      webView.style.display = "flex";
      offlineScreen.style.display = "none";
      onlineContent.style.display = "none";

      try {
        const res = await fetch("/ping");
        const data = await res.json();
        if (data.online) {
          onlineContent.style.display = "block";
          if (!galleryGrid.innerHTML) renderCards(defaultCards);
          webSearchInput.focus();
        } else {
          offlineScreen.style.display = "flex";
        }
      } catch (e) {
        offlineScreen.style.display = "flex";
      }
    }

    function closeWebInterface() {
      webView.style.display = "none";
      chatView.style.display = "flex";
      input.focus();
    }

    function setTab(btn, name) {
      document.querySelectorAll(".web-tab").forEach(b => b.classList.remove("active"));
      btn.classList.add("active");
      resultsLabel.textContent = "Showing results in " + name;
    }

    function quickTopic(topic) {
      webSearchInput.value = topic;
      toggleClearInput();
      runWebSearch();
    }

    webSearchInput.addEventListener("keydown", (e) => {
      if (e.key === "Enter") runWebSearch();
    });

    async function runWebSearch() {
      const q = webSearchInput.value.trim();
      if (!q) return;
      toggleClearInput();
      clearResultsBtn.style.display = "flex";
      resultsLabel.textContent = "Searching the web for '" + q + "'...";
      summaryCard.style.display = "block";
      summaryTitle.textContent = q;
      summaryBody.textContent = "Fetching live web summary and images...";

      try {
        const res = await fetch("/webexplore?q=" + encodeURIComponent(q));
        const data = await res.json();
        if (!data.online) {
          onlineContent.style.display = "none";
          offlineScreen.style.display = "flex";
          return;
        }
        summaryBody.textContent = data.summary || ("Showing visual and web results for " + q + ".");
        resultsLabel.textContent = "Showing live results for '" + q + "'";
        if (data.images && data.images.length > 0) {
          renderCards(data.images.map((url, idx) => ({
            title: q + " #" + (idx + 1),
            author: "Wikimedia / Web",
            tag: "Web Visual",
            img: url
          })));
        }
      } catch (err) {
        onlineContent.style.display = "none";
        offlineScreen.style.display = "flex";
      }
    }

    // ================= TEXT CHAT =================
    input.addEventListener("keydown", (e) => {
      if (e.key === "Enter" && !e.shiftKey) {
        e.preventDefault();
        sendMessage();
      }
    });

    function clearChatHistory() {
      history = [];
      chatBox.innerHTML = '<div class="msg bot">Chat cleared! Hi, I\'m Glitz. Ask me anything!</div>';
      input.focus();
    }

    function addBubble(text, cls, allowDelete = false) {
      const div = document.createElement("div");
      div.className = "msg " + cls;
      const span = document.createElement("span");
      span.textContent = text;
      div.appendChild(span);

      if (allowDelete) {
        const del = document.createElement("button");
        del.className = "msg-del";
        del.innerHTML = "&#10005;";
        del.title = "Remove response";
        del.onclick = () => div.remove();
        div.appendChild(del);
      }

      chatBox.appendChild(div);
      chatBox.scrollTop = chatBox.scrollHeight;
      return { div, span };
    }

    async function sendMessage() {
      const text = input.value.trim();
      if (!text) return;

      input.value = "";
      input.disabled = true;
      sendBtn.disabled = true;

      addBubble(text, "user", false);
      history.push({ role: "user", content: text });
      if (history.length > 6) history = history.slice(-6);

      const botMsg = addBubble("Glitz is thinking...", "bot typing", true);

      try {
        const res = await fetch(apiUrl, {
          method: "POST",
          headers: { "Content-Type": "application/json" },
          body: JSON.stringify({
            model: "glitz",
            messages: history,
            think: false,
            keep_alive: -1,
            stream: true
          })
        });

        if (!res.ok) throw new Error("HTTP " + res.status);

        const reader = res.body.getReader();
        const decoder = new TextDecoder();
        let fullReply = "";
        botMsg.div.classList.remove("typing");
        botMsg.span.textContent = "";

        while (true) {
          const { done, value } = await reader.read();
          if (done) break;
          const lines = decoder.decode(value, { stream: true }).split("\n");
          for (const line of lines) {
            if (!line.trim()) continue;
            const json = JSON.parse(line);
            if (json.message && json.message.content) {
              fullReply += json.message.content;
              botMsg.span.textContent = fullReply;
              chatBox.scrollTop = chatBox.scrollHeight;
            }
          }
        }
        history.push({ role: "assistant", content: fullReply });
      } catch (err) {
        botMsg.div.classList.remove("typing");
        botMsg.span.textContent = "Error: " + err.message;
      }

      input.disabled = false;
      sendBtn.disabled = false;
      input.focus();
    }
  </script>

  <script>
    (() => {
      const root = document.documentElement;
      const reduceMotion = window.matchMedia && window.matchMedia('(prefers-reduced-motion: reduce)').matches;
      if (!reduceMotion) {
        let frame = 0;
        window.addEventListener('pointermove', (event) => {
          if (frame) cancelAnimationFrame(frame);
          frame = requestAnimationFrame(() => {
            root.style.setProperty('--lg-pointer-x', `${event.clientX}px`);
            root.style.setProperty('--lg-pointer-y', `${event.clientY}px`);
            frame = 0;
          });
        }, { passive: true });
      }
    })();
  </script>

</body>
</html>
'@

[System.IO.File]::WriteAllText($htmlPath, $htmlContent, (New-Object System.Text.UTF8Encoding($false)))

# 6. Always Save a Self-Contained Copy of This Script & Create Desktop Shortcut
$scriptSavePath = "$folder\Start-Glitz.ps1"
if ($PSCommandPath -and (Test-Path $PSCommandPath)) {
    if ($PSCommandPath -ne $scriptSavePath) {
        Copy-Item -Path $PSCommandPath -Destination $scriptSavePath -Force
    }
} elseif ($MyInvocation.MyCommand.ScriptBlock) {
    $MyInvocation.MyCommand.ScriptBlock.ToString() | Set-Content -Path $scriptSavePath -Encoding UTF8
}

$desktopPath = [Environment]::GetFolderPath("Desktop")
$shortcutPath = "$desktopPath\Glitz AI.lnk"
$WshShell = New-Object -ComObject WScript.Shell
$Shortcut = $WshShell.CreateShortcut($shortcutPath)
$Shortcut.TargetPath = "powershell.exe"
$Shortcut.Arguments = "-NoExit -ExecutionPolicy Bypass -File `"$scriptSavePath`""
$Shortcut.WorkingDirectory = $folder
$Shortcut.IconLocation = "$icoPath,0"
$Shortcut.Description = "Launch Glitz AI Chatbot"
$Shortcut.Save()

# 7. Serve over localhost:8085 (UI + Internet Check + Web Explore) & open in Edge App Mode
Write-Host "Opening Glitz Window..." -ForegroundColor Green
$edgePath = "${env:ProgramFiles(x86)}\Microsoft\Edge\Application\msedge.exe"
if (-not (Test-Path $edgePath)) { $edgePath = "$env:ProgramFiles\Microsoft\Edge\Application\msedge.exe" }

$appUrl = "http://" + "localhost:8085/"
if (Test-Path $edgePath) {
    Start-Process $edgePath -ArgumentList "--app=$appUrl"
} else {
    Start-Process $appUrl
}

Add-Type -AssemblyName System.Web

$listener = New-Object System.Net.HttpListener
$listener.Prefixes.Add($appUrl)
$listener.Start()
Write-Host "Glitz UI & Web Explorer Server running! Keep this window open while chatting (Press Ctrl+C to stop)." -ForegroundColor Yellow

while ($listener.IsListening) {
    $context = $listener.GetContext()
    $reqUrl = $context.Request.Url.AbsolutePath

    if ($reqUrl -eq "/ping") {
        [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
        $isOnline = $false
        try {
            $resp = Invoke-WebRequest -Uri "http://msftconnecttest.com" -UseBasicParsing -TimeoutSec 5 -ErrorAction Stop
            if ($resp.StatusCode -eq 200) { $isOnline = $true }
        } catch {
            try {
                $resp2 = Invoke-WebRequest -Uri "https://google.com" -UseBasicParsing -TimeoutSec 5 -ErrorAction Stop
                if ($resp2.StatusCode -eq 204 -or $resp2.StatusCode -eq 200) { $isOnline = $true }
            } catch {
                $isOnline = $false
            }
        }
        $jsonResp = @{ online = $isOnline } | ConvertTo-Json -Compress
        $bytes = [System.Text.Encoding]::UTF8.GetBytes($jsonResp)
        $context.Response.ContentType = "application/json; charset=utf-8"
        $context.Response.ContentLength64 = $bytes.Length
        $context.Response.OutputStream.Write($bytes, 0, $bytes.Length)
        $context.Response.Close()
    }
    elseif ($reqUrl -eq "/webexplore") {
        [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
        $rawQuery = $context.Request.QueryString["q"]
        $isOnline = $false
        $summary = ""
        $images = @()

        if ($rawQuery) {
            $encodedQ = [System.Web.HttpUtility]::UrlEncode($rawQuery)
            try {
                $wikiUrl = "https://en.wikipedia.org/w/api.php?action=query&generator=search&gsrsearch=$encodedQ&gsrlimit=6&prop=extracts|pageimages&exintro&explaintext&exsentences=2&piprop=thumbnail&pithumbsize=600&format=json"
                $wiki = Invoke-RestMethod -Uri $wikiUrl -Headers @{ "User-Agent" = "GlitzAI/1.0" } -TimeoutSec 5 -ErrorAction Stop
                $isOnline = $true

                if ($wiki.query -and $wiki.query.pages) {
                    $pages = $wiki.query.pages.PSObject.Properties.Value | Sort-Object index
                    foreach ($p in $pages) {
                        if (-not $summary -and $p.extract) {
                            $summary = $p.extract
                        }
                        if ($p.thumbnail -and $p.thumbnail.source) {
                            $images += $p.thumbnail.source
                        }
                    }
                }
            } catch {
                $isOnline = $false
            }
        }

        $jsonResp = @{ online = $isOnline; summary = $summary; images = $images } | ConvertTo-Json -Compress
        $bytes = [System.Text.Encoding]::UTF8.GetBytes($jsonResp)
        $context.Response.ContentType = "application/json; charset=utf-8"
        $context.Response.ContentLength64 = $bytes.Length
        $context.Response.OutputStream.Write($bytes, 0, $bytes.Length)
        $context.Response.Close()
    }
    else {
        $bytes = [System.IO.File]::ReadAllBytes($htmlPath)
        $context.Response.ContentType = "text/html; charset=utf-8"
        $context.Response.ContentLength64 = $bytes.Length
        $context.Response.OutputStream.Write($bytes, 0, $bytes.Length)
        $context.Response.Close()
    }
}
