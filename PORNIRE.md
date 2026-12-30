# Cum pornești jocul la tine

Ai nevoie de un cont Roblox și de [Roblox Studio](https://create.roblox.com), gratuit.
Nu trebuie să știi programare.

1. Descarcă `AI-Explorers.rbxl` și `AI-Explorers-Arena.rbxl` de la [ultima versiune](https://github.com/punctul-it/ai-explorers/releases/latest).
2. Deschide `AI-Explorers.rbxl` în Studio și apasă **Play**. Jocul merge direct în Studio.
3. Înainte să-l pui online, scoate logo-urile partenerilor și ale autorilor. Nu ai voie să le
   folosești; vezi [LICENTE.md](LICENTE.md).
4. Ca să-l pui online: **File → Publish to Roblox As → Create new experience**.
5. Ca să se salveze progresul și în Studio: **Game Settings → Security → Enable Studio Access
   to API Services**. În jocul publicat, salvarea merge singură.

## Arena (quiz pentru 2–10 copii)

Arena este un al doilea place, din aceeași experiență.

1. Deschide `AI-Explorers-Arena.rbxl` și publică-l ca place nou în experiența ta.
2. Pune ID-ul lui în `ReplicatedStorage.Shared.Config`, la `ArenaPlaceId`.
3. Pune ID-ul stației tale la `STATIA`, în `Duel.server.lua` și `Duel.client.lua` din Arena.

Fără pașii ăștia, sălile merg, dar butonul ARENA nu te duce în copia ta.

## Dacă vrei să schimbi codul

Codul e în `game/src` și `arena/src`. Cum îl legi de Studio cu Rojo: [game/README.md](game/README.md).
