# Повторная генерация PNG без новых зависимостей: System.Drawing Windows.
# Геометрия соответствует design/app-icon.svg.
Add-Type -AssemblyName System.Drawing
$projectRoot = Split-Path $PSScriptRoot -Parent
$targets = @(
  @{Path='web/favicon.png'; Size=32; Scale=1.1},
  @{Path='web/icons/Icon-192.png'; Size=192; Scale=1.1},
  @{Path='web/icons/Icon-512.png'; Size=512; Scale=1.1},
  @{Path='web/icons/Icon-maskable-192.png'; Size=192; Scale=0.86},
  @{Path='web/icons/Icon-maskable-512.png'; Size=512; Scale=0.86}
)
foreach ($target in $targets) {
  $size = [int]$target.Size
  $large = [System.Drawing.Bitmap]::new($size*4, $size*4)
  $graphics = [System.Drawing.Graphics]::FromImage($large)
  $amber = [System.Drawing.Pen]::new([System.Drawing.ColorTranslator]::FromHtml('#FFC46B'),20)
  $light = [System.Drawing.Pen]::new([System.Drawing.ColorTranslator]::FromHtml('#F2F5F8'),20)
  $small = [System.Drawing.Bitmap]::new($size,$size)
  $outputGraphics = [System.Drawing.Graphics]::FromImage($small)
  try {
    $graphics.Clear([System.Drawing.ColorTranslator]::FromHtml('#101923'))
    $graphics.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
    $factor = [single]($size*4/512)
    $graphics.ScaleTransform($factor,$factor)
    $graphics.TranslateTransform(256,256)
    $graphics.ScaleTransform([single]$target.Scale,[single]$target.Scale)
    $graphics.TranslateTransform(-256,-256)
    foreach ($pen in @($amber,$light)) {
      $pen.StartCap = [System.Drawing.Drawing2D.LineCap]::Round
      $pen.EndCap = [System.Drawing.Drawing2D.LineCap]::Round
    }
    $graphics.DrawArc($amber,152,156,208,208,180,180)
    $graphics.DrawLine($light,128,300,384,300)
    $graphics.DrawLine($light,128,348,384,348)
    $outputGraphics.Clear([System.Drawing.ColorTranslator]::FromHtml('#101923'))
    $outputGraphics.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
    $outputGraphics.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::HighQuality
    $outputGraphics.DrawImage($large,0,0,$size,$size)
    $small.Save((Join-Path $projectRoot $target.Path),[System.Drawing.Imaging.ImageFormat]::Png)
  } finally {
    $outputGraphics.Dispose(); $small.Dispose(); $graphics.Dispose(); $large.Dispose(); $amber.Dispose(); $light.Dispose()
  }
}
