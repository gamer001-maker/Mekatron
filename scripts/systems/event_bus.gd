# Ortak olay hattı (autoload: EventBus).
# Sistemler birbirini doğrudan çağırmak yerine buradaki sinyallerle haberleşir.
extends Node

@warning_ignore_start("unused_signal")
signal money_changed(amount: int)
signal hand_changed(count: int)
signal cart_changed(count: int)
signal depot_changed(count: int)
## Bir hücre kazıldı. depth: yeni derinlik (metre), top: hücre tabanının dünya konumu.
signal cell_dug(cell: Vector2i, depth: float, top: Vector3)
signal ore_found(position: Vector3)
signal ore_sold(count: int, income: int)
## Gün bitti. income: o gün satıştan gelen para.
signal day_ended(day: int, income: int)
## Mağaza panelinin açılması istendi.
signal shop_requested
signal item_bought(item: ShopItem)
## Ekranda kısa süre görünen bilgi. key: çeviri anahtarı.
signal message_requested(key: String)
## Nişangahın altındaki ipucu. Boş anahtar ipucunu gizler.
signal prompt_changed(key: String)
