#!/usr/bin/env python3
"""
Generates studio-grade App Store & Google Play promotional mockups
from raw in-app screenshots with localized headlines, badges,
stadium lighting backgrounds, and sleek device frames.
"""

import os
import math
from PIL import Image, ImageDraw, ImageFont, ImageFilter

SORA_FONT = "assets/fonts/Sora.ttf"
MANROPE_FONT = "assets/fonts/Manrope.ttf"

# 8 screens x 6 languages (en-GB uses en copy)
COPY = {
    "tr": {
        "01_home_arena": ("FUTBOL ARENASI", "7 Efsane Mod\nTek Bir Stadyumda", "Tic-Tac-Toe, Transfer Yolu, Kimim Ben ve dahası"),
        "02_football_sos_board": ("FUTBOL SOS 3x3", "Kesişen Kulüpleri\nYıldızlarla Birleştir", "35 saniye içinde doğru futbolcuyu bul, seriyi kazan"),
        "03_online_match": ("2 TAKIM 1 OYUNCU", "Hızlı 1v1 Düelloda\nRakibini Mat Et", "İki kulübün ortak yıldızını herkesten önce yaz"),
        "04_player_search": ("400+ GERÇEK YILDIZ", "Anında Ara,\nDoğru Hamleyi Yap", "Türkçe ve aksansız akıllı futbolcu arama motoru"),
        "05_match_result": ("KİMİM BEN?", "5 İpucundan\nGizemli Yıldızı Bil", "Kariyer istatistiklerini çöz, ELO puanını yükselt"),
        "06_leaderboard": ("KÜRESEL LİDERLİK", "Zirveye Tırman,\nŞampiyon Ol", "Gerçek zamanlı ELO sıralamasında yerini al"),
        "07_profile": ("MENAJER PROFİLİ", "Rozetleri Topla,\nTarzını Yansıt", "Kariyer istatistikleri, özel çerçeveler ve başarımlar"),
        "08_daily_challenge": ("GÜNLÜK GÖREV", "Her Gün Yeni\n4 Aşamalı Bulmaca", "Günlük serini koru, ekstra ödülleri kap"),
    },
    "en": {
        "01_home_arena": ("FOOTBALL ARENA", "7 Iconic Modes\nIn One Stadium", "Football SOS, Transfer Path, Who Am I & more"),
        "02_football_sos_board": ("FOOTBALL SOS 3x3", "Connect Clubs\nWith Real Legends", "Spot shared players before the 35s shot clock ends"),
        "03_online_match": ("2 TEAMS 1 PLAYER", "Outsmart Rivals\nIn 1v1 Duels", "Name the footballer who played for both clubs first"),
        "04_player_search": ("400+ REAL STARS", "Instant Smart\nPlayer Search", "Fast accent-insensitive search across top 30 clubs"),
        "05_match_result": ("WHO AM I?", "Guess The Star\nFrom 5 Clues", "Solve career stats and climb the global rankings"),
        "06_leaderboard": ("GLOBAL RANKINGS", "Climb The ELO\nLeaderboard", "Compete worldwide and prove your football IQ"),
        "07_profile": ("MANAGER PROFILE", "Unlock Frames\n& Career Badges", "Track your win rate, streak, and pro cosmetics"),
        "08_daily_challenge": ("DAILY CHALLENGE", "Fresh 4-Stage\nPuzzle Every Day", "Keep your daily streak alive and earn bonus XP"),
    },
    "de": {
        "01_home_arena": ("FUSSBALL-ARENA", "7 Kult-Modi in\nEinem Stadion", "Football SOS, Transferpfad, Wer bin ich & mehr"),
        "02_football_sos_board": ("FUSSBALL SOS 3x3", "Verbinde Vereine\nMit Echten Stars", "Finde gemeinsame Profis bevor die 35s-Uhr abläuft"),
        "03_online_match": ("2 TEAMS 1 SPIELER", "Besiege Gegner\nIm 1v1-Duell", "Nenne den Star beider Vereine schneller als alle"),
        "04_player_search": ("400+ ECHTE STARS", "Blitzschnelle\nSpielersuche", "Smarte Suche über 30 europäische Top-Klubs"),
        "05_match_result": ("WER BIN ICH?", "Errate Den Star\nAus 5 Hinweisen", "Löse Karrieredaten und steig im Ranking auf"),
        "06_leaderboard": ("WELTRANGLISTE", "Erklimme Das\nELO-Ranking", "Miss dich weltweit und beweise dein Fußball-Wissen"),
        "07_profile": ("MANAGER-PROFIL", "Sammle Rahmen\n& Abzeichen", "Verfolge Siegquote, Serie und exklusive Items"),
        "08_daily_challenge": ("TAGES-CHALLENGE", "Jeden Tag 4 Neue\nRätsel-Etappen", "Halte deine Serie und sichere dir Bonus-EP"),
    },
    "es": {
        "01_home_arena": ("ARENA DE FÚTBOL", "7 Modos Épicos\nEn Un Estadio", "Football SOS, Ruta de Fichajes, Quién Soy y más"),
        "02_football_sos_board": ("FÚTBOL SOS 3x3", "Conecta Clubes\nCon Leyendas", "Encuentra al jugador común antes de los 35s"),
        "03_online_match": ("2 CLUBES 1 JUGADOR", "Supera Rivales\nEn Duelos 1v1", "Acierta el futbolista compartido antes que nadie"),
        "04_player_search": ("400+ ESTRELLAS", "Búsqueda Inteligente\nAl Instante", "Encuentra jugadores entre los 30 mejores clubes"),
        "05_match_result": ("¿QUIÉN SOY?", "Adivina El Crack\nCon 5 Pistas", "Descifra estadísticas y sube en el ranking global"),
        "06_leaderboard": ("RANKING GLOBAL", "Escala En La\nTabla ELO", "Compite en todo el mundo y demuestra tu nivel"),
        "07_profile": ("PERFIL MÁNAGER", "Desbloquea Marcos\nY Logros", "Consulta tu racha, victorias y cosméticos Pro"),
        "08_daily_challenge": ("RETO DIARIO", "Nuevo Desafío\nDe 4 Fases Hoy", "Mantén tu racha diaria y gana XP extra"),
    },
    "fr": {
        "01_home_arena": ("ARÈNE FOOTBALL", "7 Modes Cultes\nDans Un Stade", "Football SOS, Parcours, Qui Suis-Je et plus"),
        "02_football_sos_board": ("FOOTBALL SOS 3x3", "Reliez Les Clubs\nAvec Des Légendes", "Trouvez le joueur commun avant la fin des 35s"),
        "03_online_match": ("2 CLUBS 1 JOUEUR", "Dominez Vos\nDuels En 1v1", "Citez le joueur passé par les deux clubs en premier"),
        "04_player_search": ("400+ VRAIES STARS", "Recherche Rapide\nEt Intelligente", "Trouvez n'importe quel joueur parmi 30 grands clubs"),
        "05_match_result": ("QUI SUIS-JE ?", "Devinez La Star\nEn 5 Indices", "Analysez sa carrière et grimpez au classement"),
        "06_leaderboard": ("CLASSEMENT MONDIAL", "Grimpez Dans Le\nTop ELO Mondial", "Affrontez le monde et prouvez votre culture foot"),
        "07_profile": ("PROFIL MANAGER", "Débloquez Cadres\nEt Trophées", "Suivez vos victoires, séries et styles Pro"),
        "08_daily_challenge": ("DÉFI DU JOUR", "4 Nouvelles Étapes\nChaque Jour", "Gardez votre série active et gagnez des bonus"),
    },
    "it": {
        "01_home_arena": ("ARENA CALCIO", "7 Modalità Epiche\nIn Uno Stadio", "Football SOS, Percorso Trasferimenti, Chi Sono e altro"),
        "02_football_sos_board": ("CALCIO SOS 3x3", "Collega I Club\nCon Le Leggende", "Trova il calciatore in comune entro 35 secondi"),
        "03_online_match": ("2 CLUB 1 GIOCATORE", "Sfida I Rivali\nIn Duelli 1v1", "Nomina per primo chi ha giocato in entrambi i club"),
        "04_player_search": ("400+ CAMPIONI", "Ricerca Rapida\nE Intelligente", "Cerca tra i migliori 30 club europei in un attimo"),
        "05_match_result": ("CHI SONO?", "Indovina La Star\nDa 5 Indizi", "Risolvi le statistiche e scala la classifica"),
        "06_leaderboard": ("CLASSIFICA GLOBALE", "Scala La Vettta\nDel Ranking ELO", "Competi nel mondo e dimostra il tuo QI calcistico"),
        "07_profile": ("PROFILO MANAGER", "Sblocca Cornici\nE Trofei", "Monitora vittorie, serie e stili esclusivi Pro"),
        "08_daily_challenge": ("SFIDA GIORNALIERA", "Nuovo Puzzle A\n4 Fasi Ogni Giorno", "Mantieni la serie attiva e ottieni XP bonus"),
    },
}

LOCALE_CONFIGS = [
    {"lang": "tr", "ios_dir": "tr", "android_dir": "tr-TR"},
    {"lang": "en", "ios_dir": "en-US", "android_dir": "en-US"},
    {"lang": "en", "ios_dir": "en-GB", "android_dir": "en-GB"},
    {"lang": "es", "ios_dir": "es-ES", "android_dir": "es-ES"},
    {"lang": "fr", "ios_dir": "fr-FR", "android_dir": "fr-FR"},
    {"lang": "de", "ios_dir": "de-DE", "android_dir": "de-DE"},
    {"lang": "it", "ios_dir": "it", "android_dir": "it-IT"},
]

SCREEN_STEMS = [
    "01_home_arena",
    "02_football_sos_board",
    "03_online_match",
    "04_player_search",
    "05_match_result",
    "06_leaderboard",
    "07_profile",
    "08_daily_challenge",
]

# Accent color cycling per screen for visual variety
ACCENTS = [
    (163, 255, 18),   # Electric Lime
    (245, 196, 81),   # Trophy Gold
    (56, 189, 248),   # Sky Blue
    (163, 255, 18),   # Electric Lime
    (245, 196, 81),   # Trophy Gold
    (56, 189, 248),   # Sky Blue
    (163, 255, 18),   # Electric Lime
    (245, 196, 81),   # Trophy Gold
]


def create_stadium_background(w: int, h: int, accent: tuple) -> Image.Image:
    """Creates a lush dark stadium gradient with subtle spotlight & pitch arcs."""
    bg = Image.new("RGB", (w, h), (7, 19, 14))
    px = bg.load()
    top_c = (11, 34, 24)
    mid_c = (8, 22, 16)
    bot_c = (5, 12, 9)

    for y in range(h):
        t = y / max(1, h - 1)
        if t < 0.45:
            u = t / 0.45
            r = int(top_c[0] * (1 - u) + mid_c[0] * u)
            g = int(top_c[1] * (1 - u) + mid_c[1] * u)
            b = int(top_c[2] * (1 - u) + mid_c[2] * u)
        else:
            u = (t - 0.45) / 0.55
            r = int(mid_c[0] * (1 - u) + bot_c[0] * u)
            g = int(mid_c[1] * (1 - u) + bot_c[1] * u)
            b = int(mid_c[2] * (1 - u) + bot_c[2] * u)
        for x in range(w):
            px[x, y] = (r, g, b)

    overlay = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    od = ImageDraw.Draw(overlay)

    # Top spotlight glow
    glow_r = int(w * 0.62)
    cx, cy = w // 2, int(h * 0.16)
    for step in range(18, 0, -1):
        rad = int(glow_r * (step / 18))
        alpha = int(14 * (1 - step / 19))
        od.ellipse([cx - rad, cy - rad, cx + rad, cy + rad], fill=(*accent, alpha))

    # Subtle pitch center circle behind device
    ring_r = int(w * 0.42)
    ring_cy = int(h * 0.62)
    od.ellipse(
        [cx - ring_r, ring_cy - ring_r, cx + ring_r, ring_cy + ring_r],
        outline=(255, 255, 255, 14),
        width=max(2, w // 350),
    )
    od.line([(0, ring_cy), (w, ring_cy)], fill=(255, 255, 255, 10), width=max(2, w // 350))

    bg_rgba = bg.convert("RGBA")
    bg_rgba.alpha_composite(overlay)
    return bg_rgba


def rounded_mask(w: int, h: int, radius: int) -> Image.Image:
    mask = Image.new("L", (w, h), 0)
    draw = ImageDraw.Draw(mask)
    draw.rounded_rectangle([0, 0, w, h], radius=radius, fill=255)
    return mask


def render_mockup(
    raw_img_path: str,
    out_path: str,
    target_w: int,
    target_h: int,
    badge: str,
    headline: str,
    subtitle: str,
    accent: tuple,
    device_type: str = "iphone",  # "iphone" | "ipad" | "android"
):
    raw = Image.open(raw_img_path).convert("RGBA")
    canvas = create_stadium_background(target_w, target_h, accent)
    draw = ImageDraw.Draw(canvas, "RGBA")

    # Scale factors relative to 1290 width
    s = target_w / 1290.0
    if device_type == "ipad":
        s = target_w / 1500.0

    badge_font = ImageFont.truetype(MANROPE_FONT, max(18, int(26 * s)))
    head_font = ImageFont.truetype(SORA_FONT, max(36, int(74 * s)))
    sub_font = ImageFont.truetype(MANROPE_FONT, max(22, int(34 * s)))

    # 1. Top Pill Badge
    top_y = int(target_h * 0.042)
    bbox = draw.textbbox((0, 0), badge, font=badge_font)
    bw = bbox[2] - bbox[0]
    bh = bbox[3] - bbox[1]
    pad_x = int(28 * s)
    pad_y = int(12 * s)
    pill_w = bw + pad_x * 2
    pill_h = bh + pad_y * 2
    pill_x = (target_w - pill_w) // 2

    draw.rounded_rectangle(
        [pill_x, top_y, pill_x + pill_w, top_y + pill_h],
        radius=pill_h // 2,
        fill=(16, 26, 22, 255),
        outline=(*accent, 255),
        width=max(2, int(2.5 * s)),
    )
    draw.text(
        (pill_x + pad_x, top_y + pad_y - int(3 * s)),
        badge,
        font=badge_font,
        fill=(*accent, 255),
    )

    # 2. Headline (2 lines centered)
    head_y = top_y + pill_h + int(28 * s)
    lines = headline.split("\n")
    curr_y = head_y
    for line in lines:
        lb = draw.textbbox((0, 0), line, font=head_font)
        lw = lb[2] - lb[0]
        lh = lb[3] - lb[1]
        draw.text(
            ((target_w - lw) // 2, curr_y),
            line,
            font=head_font,
            fill=(248, 250, 252, 255),
        )
        curr_y += lh + int(18 * s)

    # 3. Subtitle
    sub_y = curr_y + int(12 * s)
    sb = draw.textbbox((0, 0), subtitle, font=sub_font)
    sw = sb[2] - sb[0]
    # Shrink subtitle if wider than 90% of canvas
    if sw > target_w * 0.90:
        sub_font = ImageFont.truetype(MANROPE_FONT, max(18, int(28 * s)))
        sb = draw.textbbox((0, 0), subtitle, font=sub_font)
        sw = sb[2] - sb[0]
    sh = sb[3] - sb[1]
    draw.text(
        ((target_w - sw) // 2, sub_y),
        subtitle,
        font=sub_font,
        fill=(180, 198, 190, 235),
    )

    # 4. Device Frame & Screen Placement
    header_bottom = sub_y + sh + int(38 * s)
    avail_h = target_h - header_bottom - int(target_h * 0.032)
    avail_w = int(target_w * (0.82 if device_type != "ipad" else 0.78))

    # Maintain raw aspect ratio inside device screen
    raw_aspect = raw.width / raw.height
    bezel = int(20 * s) if device_type != "ipad" else int(24 * s)

    screen_h = avail_h - bezel * 2
    screen_w = int(screen_h * raw_aspect)
    if screen_w > avail_w - bezel * 2:
        screen_w = avail_w - bezel * 2
        screen_h = int(screen_w / raw_aspect)

    frame_w = screen_w + bezel * 2
    frame_h = screen_h + bezel * 2
    frame_x = (target_w - frame_w) // 2
    frame_y = header_bottom + max(0, (avail_h - frame_h) // 2)

    outer_radius = int(76 * s) if device_type != "ipad" else int(46 * s)
    inner_radius = int(60 * s) if device_type != "ipad" else int(30 * s)

    # Soft Drop Shadow
    shadow_layer = Image.new("RGBA", (target_w, target_h), (0, 0, 0, 0))
    sd = ImageDraw.Draw(shadow_layer)
    sd.rounded_rectangle(
        [frame_x + int(8 * s), frame_y + int(18 * s), frame_x + frame_w + int(8 * s), frame_y + frame_h + int(28 * s)],
        radius=outer_radius,
        fill=(0, 0, 0, 175),
    )
    shadow_layer = shadow_layer.filter(ImageFilter.GaussianBlur(radius=int(24 * s)))
    canvas.alpha_composite(shadow_layer)
    draw = ImageDraw.Draw(canvas)

    # Metallic Outer Frame
    draw.rounded_rectangle(
        [frame_x, frame_y, frame_x + frame_w, frame_y + frame_h],
        radius=outer_radius,
        fill=(18, 22, 24, 255),
        outline=(82, 95, 90, 255),
        width=max(2, int(4 * s)),
    )

    # Resize and mask screenshot
    resized_raw = raw.resize((screen_w, screen_h), Image.Resampling.LANCZOS)
    mask = rounded_mask(screen_w, screen_h, inner_radius)
    canvas.paste(resized_raw, (frame_x + bezel, frame_y + bezel), mask)

    # Subtle inner glass edge
    draw.rounded_rectangle(
        [frame_x + bezel, frame_y + bezel, frame_x + bezel + screen_w, frame_y + bezel + screen_h],
        radius=inner_radius,
        outline=(255, 255, 255, 35),
        width=max(1, int(2 * s)),
    )

    canvas.convert("RGB").save(out_path, "PNG", optimize=True)


def main():
    total = 0
    for cfg in LOCALE_CONFIGS:
        lang = cfg["lang"]
        ios_dir = cfg["ios_dir"]
        android_dir = cfg["android_dir"]
        copy_map = COPY[lang]

        for idx, stem in enumerate(SCREEN_STEMS):
            badge, headline, subtitle = copy_map[stem]
            accent = ACCENTS[idx % len(ACCENTS)]

            # 1. iOS iPhone 6.7" (1290x2796)
            ios_src = f"ios/fastlane/screenshots/{ios_dir}/{stem}.png"
            if os.path.exists(ios_src):
                render_mockup(
                    ios_src,
                    f"fastlane/screenshots/{ios_dir}/{stem}.png",
                    1290,
                    2796,
                    badge,
                    headline,
                    subtitle,
                    accent,
                    device_type="iphone",
                )
                total += 1

            # 2. iOS iPad Pro 12.9" (2048x2732)
            ipad_src = f"ios/fastlane/screenshots/{ios_dir}/ipad_{stem}.png"
            if os.path.exists(ipad_src):
                render_mockup(
                    ipad_src,
                    f"fastlane/screenshots/{ios_dir}/ipad_{stem}.png",
                    2048,
                    2732,
                    badge,
                    headline,
                    subtitle,
                    accent,
                    device_type="ipad",
                )
                total += 1

            # 3. Android Phone (1080x1920)
            and_src = f"android/fastlane/metadata/android/{android_dir}/images/phoneScreenshots/{stem}.png"
            if os.path.exists(and_src):
                out_a1 = f"fastlane/metadata/android/{android_dir}/images/phoneScreenshots/{stem}.png"
                os.makedirs(os.path.dirname(out_a1), exist_ok=True)
                render_mockup(
                    and_src,
                    out_a1,
                    1080,
                    1920,
                    badge,
                    headline,
                    subtitle,
                    accent,
                    device_type="android",
                )
                # Also mirror back to android/fastlane/metadata/android so both match
                Image.open(out_a1).save(and_src, "PNG")
                total += 1

        print(f"Generated mockups for locale: {ios_dir} / {android_dir}")

    print(f"All store mockups generated! Total: {total}")


if __name__ == "__main__":
    main()
