#!/usr/bin/env python3
import json

with open("assets/dataset/players.json", "r", encoding="utf-8") as f:
    players = json.load(f)

with open("assets/dataset/player_team_history.json", "r", encoding="utf-8") as f:
    history = json.load(f)

with open("assets/dataset/answer_index.json", "r", encoding="utf-8") as f:
    answer_index = json.load(f)

with open("assets/dataset/trivia_en.json", "r", encoding="utf-8") as f:
    trivia_en = json.load(f)

existing_pids = {p["id"] for p in players}
existing_names = {p["normalizedName"] for p in players}

new_players_data = [
    {
        "player": {
            "id": "player_0404",
            "name": "Pedro",
            "normalizedName": "pedro",
            "aliases": [
                "Pedro",
                "Pedro Rodriguez",
                "Pedro Rodríguez",
                "Pedro Ledesma",
                "Pedro Rodriguez Ledesma"
            ],
            "nationality": "ES",
            "position": "FW",
            "verified": True,
            "eaFcOverall": 83,
            "marketValueEuro": 40000000,
            "age": 38,
            "goalsCareer": 175,
            "assistsCareer": 112,
            "speedRating": 86,
            "clGoals": 16,
            "clues": [
                "Uyruk: ES | Mevki: Forvet / Kanat",
                "Kariyerinde 175 gol ve 112 asist üretti (Overall: 83).",
                "Oynadığı kulüpler: FC Barcelona, Chelsea, AS Roma",
                "Barcelona'nın 6 kupalı efsane sezonunda her kulvarda gol atan, Dünya Kupası ve Premier League şampiyonu İspanyol kanat.",
                "Baş harfleri: P. (5 harfli)"
            ],
            "photoAssetPath": None,
            "clubs": ["team_131", "team_631", "team_12"]
        },
        "history": [
            {
                "team_id": "team_131",
                "season_start": 2008,
                "season_end": 2015
            },
            {
                "team_id": "team_631",
                "season_start": 2015,
                "season_end": 2020
            },
            {
                "team_id": "team_12",
                "season_start": 2020,
                "season_end": 2021
            }
        ],
        "trivia_en": "World Cup, Euro, Champions League and Premier League winner who played for Barcelona, Chelsea and AS Roma."
    },
    {
        "player": {
            "id": "player_0405",
            "name": "Diego Costa",
            "normalizedName": "diego costa",
            "aliases": [
                "Diego Costa",
                "Costa",
                "diego da silva costa"
            ],
            "nationality": "ES",
            "position": "FW",
            "verified": True,
            "eaFcOverall": 86,
            "marketValueEuro": 60000000,
            "age": 37,
            "goalsCareer": 192,
            "assistsCareer": 74,
            "speedRating": 81,
            "clGoals": 11,
            "clues": [
                "Uyruk: ES | Mevki: Forvet / Santrfor",
                "Kariyerinde 192 gol ve 74 asist üretti (Overall: 86).",
                "Oynadığı kulüpler: Atlético Madrid, Chelsea",
                "Savaşçı tarzıyla hem Atlético Madrid ile La Liga hem de Chelsea ile iki Premier League şampiyonluğu yaşayan İspanyol santrfor.",
                "Baş harfleri: D.C. (10 harfli)"
            ],
            "photoAssetPath": None,
            "clubs": ["team_13", "team_631"]
        },
        "history": [
            {
                "team_id": "team_13",
                "season_start": 2010,
                "season_end": 2014
            },
            {
                "team_id": "team_631",
                "season_start": 2014,
                "season_end": 2017
            },
            {
                "team_id": "team_13",
                "season_start": 2018,
                "season_end": 2020
            }
        ],
        "trivia_en": "Fierce striker who won La Liga with Atlético Madrid and two Premier League titles with Chelsea."
    },
    {
        "player": {
            "id": "player_0406",
            "name": "Marcos Alonso",
            "normalizedName": "marcos alonso",
            "aliases": [
                "Marcos Alonso",
                "Marcos Alonso Mendoza",
                "Alonso"
            ],
            "nationality": "ES",
            "position": "DF",
            "verified": True,
            "eaFcOverall": 81,
            "marketValueEuro": 35000000,
            "age": 35,
            "goalsCareer": 46,
            "assistsCareer": 38,
            "speedRating": 77,
            "clGoals": 2,
            "clues": [
                "Uyruk: ES | Mevki: Defans / Sol Bek",
                "Kariyerinde 46 gol ve 38 asist üretti (Overall: 81).",
                "Oynadığı kulüpler: Real Madrid, Chelsea, FC Barcelona",
                "Real Madrid altyapısından çıkıp Chelsea ile Şampiyonlar Ligi ve Premier League, Barcelona ile La Liga kazanan frikik ustası sol bek.",
                "Baş harfleri: M.A. (12 harfli)"
            ],
            "photoAssetPath": None,
            "clubs": ["team_418", "team_631", "team_131"]
        },
        "history": [
            {
                "team_id": "team_418",
                "season_start": 2009,
                "season_end": 2010
            },
            {
                "team_id": "team_631",
                "season_start": 2016,
                "season_end": 2022
            },
            {
                "team_id": "team_131",
                "season_start": 2022,
                "season_end": 2024
            }
        ],
        "trivia_en": "Spanish left-back who played for Real Madrid, won the Champions League with Chelsea, and won La Liga with Barcelona."
    }
]

last_hist_num = len(history)

for item in new_players_data:
    p = item["player"]
    pid = p["id"]
    if pid in existing_pids:
        print(f"Skipping {pid}, already exists")
        continue

    players.append(p)
    existing_pids.add(pid)
    trivia_en[pid] = item["trivia_en"]

    # History entries
    for h in item["history"]:
        last_hist_num += 1
        hist_id = f"hist_{last_hist_num:04d}"
        history.append({
            "id": hist_id,
            "player_id": pid,
            "playerId": pid,
            "team_id": h["team_id"],
            "teamId": h["team_id"],
            "season_start": h["season_start"],
            "season_end": h["season_end"],
            "seasonStart": h["season_start"],
            "seasonEnd": h["season_end"],
            "verified": True,
            "confidence": 1.0
        })

    # Update answer_index for all combinations of clubs
    clubs = list(set(p["clubs"]))
    for i in range(len(clubs)):
        for j in range(i + 1, len(clubs)):
            pair = sorted([clubs[i], clubs[j]])
            key = f"{pair[0]}|{pair[1]}"
            if key not in answer_index:
                answer_index[key] = []
            if pid not in answer_index[key]:
                answer_index[key].append(pid)
                print(f"Added {p['name']} ({pid}) to pair {key}")

# Write back formatted JSON
with open("assets/dataset/players.json", "w", encoding="utf-8") as f:
    json.dump(players, f, ensure_ascii=False, indent=2)

with open("assets/dataset/player_team_history.json", "w", encoding="utf-8") as f:
    json.dump(history, f, ensure_ascii=False, indent=2)

with open("assets/dataset/answer_index.json", "w", encoding="utf-8") as f:
    json.dump(answer_index, f, ensure_ascii=False, indent=2)

with open("assets/dataset/trivia_en.json", "w", encoding="utf-8") as f:
    json.dump(trivia_en, f, ensure_ascii=False, indent=2)

print(f"Successfully updated dataset! Total players: {len(players)}, Total history: {len(history)}")

