# Mekatron

Birinci şahıs, low-poly, 3D maden işletmesi oyunu. Godot 4 ile geliştiriliyor, PC için Steam'e çıkacak.
Kurallar ve mimari için: [AGENTS.md](AGENTS.md).

## Kurulum

1. [Git](https://git-scm.com/) ve [Git LFS](https://git-lfs.com/) kurulu olsun. Sonra bir kez çalıştır:
   ```
   git lfs install
   ```
2. Repoyu klonla:
   ```
   git clone https://github.com/gamer001-maker/Mekatron.git
   ```
3. Godot 4'ü kur. **İkiniz de aynı sürümü kullanın.**
   Godot sürümü: `4.x` (projeyi oluşturan kişi tam sürümü buraya yazacak)
4. Godot'u açıp repo klasöründeki `project.godot` dosyasını içe aktar.

## Godot projesini ilk kez oluştururken

Projeyi oluşturan kişi, Godot'un "Yeni Proje" ekranında:
- Proje klasörü olarak bu repo klasörünün kökünü seçer.
- **Version Control Metadata** seçeneğini **None** yapar. Repoda `.gitignore` ve
  `.gitattributes` zaten hazır, Godot'un bunları değiştirmesine gerek yok.
- Renderer olarak **Forward+** seçer.

## Klasörler

| Klasör | İçerik |
| --- | --- |
| `assets/` | Modeller, dokular, sesler, fontlar |
| `scenes/` | Godot sahneleri |
| `scripts/` | GDScript dosyaları |
| `data/` | Denge ve tanım dosyaları |
| `localization/` | Türkçe ve İngilizce metinler |
| `docs/` | Oyun tasarımı ve görsel referanslar |
