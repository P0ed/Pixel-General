# Regional scenarios

In HQ, choose **Start scenario**. Select a thumbnail to see its name in the status display and confirm to set up a two-player battle. The bottom-right button opens **Random** with the usual generation and spawn controls. Regional battles use the HQ roster and a human or AI opponent from another team. The starting positions are fixed. There is no campaign order.

## Map coverage

Each grid is a north-up square in a local WGS 84 azimuthal equidistant projection centered on the listed latitude and longitude. Starting cities are listed in seat order. Players can use any eligible countries.

| Map | Center | Width | Tile width | First city | Second city |
| --- | --- | ---: | ---: | --- | --- |
| Mariupol | 47.42° N, 37.57° E | 256 km | 4 km | Polohy | Khrustalnyi |
| Crimean Peninsula | 45.58° N, 34.45° E | 384 km | 6 km | Simferopol | Melitopol |
| Kyiv | 50.43° N, 30.52° E | 256 km | 4 km | Malyn | Zolotonosha |
| East Germany | 51.94° N, 12.58° E | 640 km | 10 km | Erfurt | Szczecin |
| Belarus | 53.48° N, 28.02° E | 768 km | 12 km | Brest | Vitebsk |
| Kursk | 51.72° N, 36.19° E | 256 km | 4 km | Sumy | Livny |
| Rostov-on-Don | 47.28° N, 39.83° E | 256 km | 4 km | Kushchyovskaya | Belaya Kalitva |
| Moscow | 55.76° N, 37.62° E | 256 km | 4 km | Obninsk | Aleksandrov |

## Geography and credits

The maps were prepared offline from data accessed on 26 December 2026.

- [ESA WorldCover](https://esa-worldcover.org/en/data-access) supplied tree cover, water and wetland classes. Zanaga et al. (2022), [ESA WorldCover 10 m 2021 v200](https://doi.org/10.5281/zenodo.7254221), [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). © ESA WorldCover project 2021 / Contains modified Copernicus Sentinel data (2021) processed by ESA WorldCover consortium.
- NOAA National Centers for Environmental Information (2022), [ETOPO 2022 15 Arc-Second Global Relief Model](https://doi.org/10.25921/fd45-gt74). The [surface elevation grids](https://www.ncei.noaa.gov/products/etopo-global-relief-model) supplied elevation and local relief.
- [Natural Earth 1:10m physical vectors](https://www.naturalearthdata.com/downloads/10m-physical-vectors/) supplied land polygons, rivers and lake centerlines, including the Europe supplement. Public domain.
- [GeoNames](https://www.geonames.org/export/) supplied settlement coordinates from the [cities5000 extract](https://download.geonames.org/export/dump/cities5000.zip), [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/).

Land cover was sampled from WorldCover overviews and aggregated by grid cell. Regional thresholds preserve wooded areas and uplands at the different scales. River tiles also represent reservoirs, lagoons and parts of the southern Belarus wetlands. Coastlines, channels, the Perekop isthmus and the passes through the Crimean Mountains were simplified to fit the grid.

Selected towns were snapped to nearby playable land. Some cities occupy two districts. COR routed roads and bridges between cities. Airfields, ports, starting positions and ownership serve gameplay. Each side begins with three airfields, including one next to its starting city. The grids represent broad regions and do not depict political boundaries or historical orders of battle.

## Editing a map

Run **MapEditor** from the Xcode project on macOS. Use **File → New** or **File → Open**, enter a display name, choose a palette tile, then click or drag on the board. Each stroke is one undo step. Coordinates on the board use COR's origin at the southwest corner. Resolve validation messages before saving.

Save the file in [COR/Scenarios](COR/Scenarios) with a lowercase `.pgmap` extension and rebuild PG. The picker sorts by filename and shows up to 16 thumbnails per page. Existing saves retain their own terrain and units.

### File format

The first line is a nonempty display name. It is followed by 64 rows of 64 symbols in UTF-8. Rows run from north to south and columns from west to east. The first tile is `[0, 63]`. Road directions and junctions are derived when the map loads.

| Symbols | Terrain in order |
| --- | --- |
| `.` `f` `h` `^` `t` | Field, forest, hill, mountain, trenches |
| `~` `r` | Sea, river |
| `+` `-` `\|` | Road, east–west bridge, north–south bridge |
| `C` `A` `P` | City district, airfield, port |
| `1` `2` | Starting city districts for the HQ player and opponent |

Use each start once, in separate cities, each touching an airfield. Cities joined along an edge form one footprint. Connect all cities by roads and bridges. A port must share edges with a city and the sea. A bridge must have roads or city tiles at both ends and river tiles or parallel bridges on both sides. Allow at least 96 non-water, non-mountain tiles for deployment. The AI supports up to 128 settlement tiles total, counting city districts, starts, ports and airfields.
