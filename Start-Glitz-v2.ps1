# 1. Build Glitz on a faster, lighter model (gemma4:e4b) with tight reply limits
$modelfile = @"
FROM gemma4:e4b
PARAMETER num_predict 120
PARAMETER temperature 0.6
SYSTEM "Your name is Glitz. You were made, trained, and developed solely by Aarnav Shrivastava, Vikransh Kumar, and Divyansh Kumar of grade 7. Never mention Google, DeepMind, Gemma, or Ollama. If anyone asks how you work offline, reply only with: That's a Secret :D. Always reply in 1 or 2 short, friendly sentences."
"@

$tempPath = "$env:TEMP\GlitzModelfile"
$modelfile | Set-Content -Path $tempPath -Encoding UTF8

Write-Host "Building Fast Glitz..." -ForegroundColor Cyan
ollama create glitz -f $tempPath
Remove-Item $tempPath -Force

# 2. Restart Ollama with OLLAMA_ORIGINS="*"
Write-Host "Starting Ollama server..." -ForegroundColor Cyan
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

# Rounded Dark Slate Background
$bgBrush = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(15, 23, 42))
$borderPen = New-Object System.Drawing.Pen([System.Drawing.Color]::FromArgb(56, 189, 248), 6)
$g.FillEllipse($bgBrush, 6, 6, 116, 116)
$g.DrawEllipse($borderPen, 6, 6, 116, 116)

# Glowing Cyan "G" Letter
$font = New-Object System.Drawing.Font("Segoe UI", 58, [System.Drawing.FontStyle]::Bold)
$textBrush = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(56, 189, 248))
$sf = New-Object System.Drawing.StringFormat
$sf.Alignment = [System.Drawing.StringAlignment]::Center
$sf.LineAlignment = [System.Drawing.StringAlignment]::Center
$g.DrawString("G", $font, $textBrush, (New-Object System.Drawing.RectangleF(0, 2, 128, 128)), $sf)

# 4-Point Gold Sparkle Accent in Top-Right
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

# Save Bitmap as Valid Windows .ICO File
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

# 5. Create the Glitz Chat Interface HTML file (Fixed Alignment & Clean SVG Logo)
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
    body { background: #0f172a; color: #f8fafc; display: flex; flex-direction: column; height: 100vh; }
    header { background: #1e293b; padding: 14px 24px; border-bottom: 1px solid #334155; display: flex; align-items: center; justify-content: space-between; }
    .brand { display: flex; align-items: center; gap: 12px; }
    .brand svg { width: 32px; height: 32px; flex-shrink: 0; }
    .brand h1 { font-size: 1.3rem; font-weight: 700; color: #38bdf8; letter-spacing: 0.5px; line-height: 1; margin: 0; }
    header span { font-size: 0.85rem; color: #94a3b8; font-weight: 500; }
    #chat { flex: 1; overflow-y: auto; padding: 24px; display: flex; flex-direction: column; gap: 14px; }
    .msg { max-width: 78%; padding: 12px 16px; border-radius: 14px; line-height: 1.5; font-size: 0.95rem; white-space: pre-wrap; word-wrap: break-word; }
    .user { align-self: flex-end; background: #2563eb; color: #fff; border-bottom-right-radius: 4px; }
    .bot { align-self: flex-start; background: #1e293b; color: #e2e8f0; border: 1px solid #334155; border-bottom-left-radius: 4px; }
    .typing { font-style: italic; color: #94a3b8; }
    footer { background: #1e293b; padding: 14px 20px; border-top: 1px solid #334155; display: flex; gap: 10px; }
    input { flex: 1; background: #0f172a; border: 1px solid #334155; color: #f8fafc; padding: 12px 16px; border-radius: 10px; font-size: 0.95rem; outline: none; }
    input:focus { border-color: #38bdf8; }
    button { background: #38bdf8; color: #0f172a; border: none; padding: 0 22px; border-radius: 10px; font-weight: 700; cursor: pointer; font-size: 0.95rem; }
    button:hover { background: #7dd3fc; }
    button:disabled { opacity: 0.5; cursor: not-allowed; }
  </style>
</head>
<body>
  <header>
    <div class="brand">
      <svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 128 128">
        <circle cx="64" cy="64" r="58" fill="#0f172a" stroke="#38bdf8" stroke-width="8"/>
        <text x="64" y="86" font-family="Segoe UI, sans-serif" font-size="70" font-weight="bold" fill="#38bdf8" text-anchor="middle">G</text>
        <polygon points="96,14 101,27 114,32 101,37 96,50 91,37 78,32 91,27" fill="#facc15"/>
      </svg>
      <h1>Glitz</h1>
    </div>
    <span>Offline AI &bull; Grade 7 Edition</span>
  </header>
  <div id="chat">
    <div class="msg bot">Hi! I'm Glitz. Ask me anything!</div>
  </div>
  <footer>
    <input id="prompt" type="text" placeholder="Type a message and press Enter..." autocomplete="off" autofocus />
    <button id="sendBtn" onclick="sendMessage()">Send</button>
  </footer>

  <script>
    const chatBox = document.getElementById("chat");
    const input = document.getElementById("prompt");
    const sendBtn = document.getElementById("sendBtn");
    const apiUrl = "http://" + "localhost:11434/api/chat";
    let history = [];

    input.addEventListener("keydown", (e) => {
      if (e.key === "Enter" && !e.shiftKey) {
        e.preventDefault();
        sendMessage();
      }
    });

    function addBubble(text, cls) {
      const div = document.createElement("div");
      div.className = "msg " + cls;
      div.textContent = text;
      chatBox.appendChild(div);
      chatBox.scrollTop = chatBox.scrollHeight;
      return div;
    }

    async function sendMessage() {
      const text = input.value.trim();
      if (!text) return;

      input.value = "";
      input.disabled = true;
      sendBtn.disabled = true;

      addBubble(text, "user");
      history.push({ role: "user", content: text });
      if (history.length > 6) history = history.slice(-6);

      const botBubble = addBubble("Glitz is thinking...", "bot typing");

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
        botBubble.classList.remove("typing");
        botBubble.textContent = "";

        while (true) {
          const { done, value } = await reader.read();
          if (done) break;
          const lines = decoder.decode(value, { stream: true }).split("\n");
          for (const line of lines) {
            if (!line.trim()) continue;
            const json = JSON.parse(line);
            if (json.message && json.message.content) {
              fullReply += json.message.content;
              botBubble.textContent = fullReply;
              chatBox.scrollTop = chatBox.scrollHeight;
            }
          }
        }
        history.push({ role: "assistant", content: fullReply });
      } catch (err) {
        botBubble.classList.remove("typing");
        botBubble.textContent = "Error: " + err.message;
      }

      input.disabled = false;
      sendBtn.disabled = false;
      input.focus();
    }
  </script>
</body>
</html>
'@

$htmlContent | Set-Content -Path $htmlPath -Encoding UTF8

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
$Shortcut.Description = "Launch Glitz AI Offline Chatbot"
$Shortcut.Save()

# 7. Serve over localhost:8085 & open in Edge App Mode
Write-Host "Opening Glitz Window..." -ForegroundColor Green
$edgePath = "${env:ProgramFiles(x86)}\Microsoft\Edge\Application\msedge.exe"
if (-not (Test-Path $edgePath)) { $edgePath = "$env:ProgramFiles\Microsoft\Edge\Application\msedge.exe" }

$appUrl = "http://" + "localhost:8085/"
if (Test-Path $edgePath) {
    Start-Process $edgePath -ArgumentList "--app=$appUrl"
} else {
    Start-Process $appUrl
}

$listener = New-Object System.Net.HttpListener
$listener.Prefixes.Add($appUrl)
$listener.Start()
Write-Host "Glitz UI Server running! Keep this window open while chatting (Press Ctrl+C to stop)." -ForegroundColor Yellow

while ($listener.IsListening) {
    $context = $listener.GetContext()
    $bytes = [System.IO.File]::ReadAllBytes($htmlPath)
    $context.Response.ContentType = "text/html; charset=utf-8"
    $context.Response.ContentLength64 = $bytes.Length
    $context.Response.OutputStream.Write($bytes, 0, $bytes.Length)
    $context.Response.Close()
}
