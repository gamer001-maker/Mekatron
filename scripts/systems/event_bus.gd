# Ortak olay hattı (autoload: EventBus).
# Sistemler birbirini doğrudan çağırmak yerine buradaki sinyallerle haberleşir.
extends Node

@warning_ignore_start("unused_signal")
signal money_changed(amount: int)
signal hand_changed(count: int)
signal cart_changed(count: int)
signal depot_changed(count: int)
## Bir hücre kazıldı. depth: yeni derinlik (metre), top: hücre tabanının dünya konumu,
## digger: kazan (oyuncu ya da işçi; bilinmiyorsa null).
signal cell_dug(cell: Vector2i, depth: float, top: Vector3, digger: Node)
signal ore_found(position: Vector3)
## Oyuncu elindeki bir demiri attı. from: çıktığı nokta, offset: ne kadar öteye.
signal ore_thrown(from: Vector3, offset: Vector3)
signal ore_sold(count: int, income: int)
## Gün bitti. income: o gün satıştan gelen para.
signal day_ended(day: int, income: int)
## Gün sonu maaşı kesildi. wages: toplam maaş, debt: ödenemeyen kısım.
signal wages_charged(day: int, income: int, wages: int, debt: int)
signal debt_changed(amount: int)
signal worker_hired(count: int)
## Oyuncu bir araca bindi (true) ya da indi (false).
signal vehicle_changed(driving: bool)
## Oyuncu çıkışı olmayan bir çukurda kaldı (true) ya da çıktı (false).
signal stuck_changed(stuck: bool)
## Mağaza panelinin açılması istendi.
signal shop_requested
signal item_bought(item: ShopItem)
## Ekranda kısa süre görünen bilgi. key: çeviri anahtarı.
signal message_requested(key: String)
## Nişangahın altındaki ipucu. Boş anahtar ipucunu gizler.
signal prompt_changed(key: String)
