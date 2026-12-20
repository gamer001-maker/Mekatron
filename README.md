# Mekatron

Birinci şahıs, low-poly, 3D maden işletmesi oyunu. Godot 4 ile geliştiriliyor, PC için Steam'e çıkacak.
Kurallar ve mimari için: [AGENTS.md](AGENTS.md).

## Kurulum

1. [Git](https://git-scm.com/), [Git LFS](https://git-lfs.com/) ve [GitHub CLI](https://cli.github.com/)
   kurulu olsun. Sonra bir kez çalıştır:
   ```
   git lfs install
   gh auth login
   ```
2. Repoyu klonla:
   ```
   git clone https://github.com/gamer001-maker/Mekatron.git
   ```
3. **Godot 4.7.2-stable** kur: [Windows için indir](https://github.com/godotengine/godot/releases/download/4.7.2-stable/Godot_v4.7.2-stable_win64.exe.zip)
   ([diğer sistemler](https://github.com/godotengine/godot/releases/tag/4.7.2-stable)).
   Zip'i aç, içindeki `.exe` dosyasını çalıştır. Standart sürümü kullan, .NET sürümünü değil.
4. Godot'u açıp repo klasöründeki `project.godot` dosyasını içe aktar.

## Godot sürümü: 4.7.2-stable

Ekipteki **herkes tam olarak bu sürümü kullanır.** Projeyi daha yeni bir sürümle (örneğin 4.8) açma:
Godot proje dosyalarını yeni sürüme çevirebilir ve proje diğerlerinde açılmayabilir.
Sürüm yükseltmeye birlikte karar verilir, herkes aynı anda geçer ve bu dosya güncellenir.

## Klasörler

| Klasör | İçerik |
| --- | --- |
| `assets/` | Modeller, dokular, sesler, fontlar |
| `scenes/` | Godot sahneleri |
| `scripts/` | GDScript dosyaları |
| `data/` | Denge ve tanım dosyaları |
| `localization/` | Türkçe ve İngilizce metinler |
| `docs/` | Oyun tasarımı ve görsel referanslar |
