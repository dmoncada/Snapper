from app.api.models import (
    AlbumArtist,
    AlbumDetailResponse,
    AlbumSearchResult,
)
from app.providers.discogs.catalog import DiscogsCatalog
from app.providers.discogs.models import (
    ReleaseRequest,
    ReleaseResponse,
    SearchRequest,
)


async def search_candidates(
    request: SearchRequest,
    discogs: DiscogsCatalog,
) -> list[AlbumSearchResult]:
    response = await discogs.search(request)

    albums = []
    for result in response.results:
        artist, separator, title = result.title.partition(" - ")

        albums.append(
            AlbumSearchResult(
                id=result.id,
                title=title if separator else result.title,
                artist=artist if separator else result.title,
                thumbnail_url=result.thumb or None,
                country=result.country,
                country_info=result.country_info,
                year=result.year,
                formats=result.format,
                genres=result.genre,
            )
        )

    return albums


async def get_release(
    album_id: int,
    discogs: DiscogsCatalog,
) -> ReleaseResponse:
    request = ReleaseRequest(release_id=album_id)
    return await discogs.get_release(request)


def release_artist(release: ReleaseResponse) -> str:
    return " ".join(
        part
        for artist in release.artists
        for part in (artist.anv or artist.name, artist.join)
        if part
    )


async def get_album(
    album_id: int,
    discogs: DiscogsCatalog,
) -> AlbumDetailResponse:
    release = await get_release(album_id, discogs)

    primary_image = next(
        (image for image in release.images if image.type == "primary"),
        release.images[0] if release.images else None,
    )

    return AlbumDetailResponse(
        id=release.id,
        title=release.title,
        artists=[
            AlbumArtist(
                id=artist.id,
                name=artist.name,
                alt_name=artist.anv or None,
                thumbnail_url=artist.thumbnail_url,
            )
            for artist in release.artists
        ],
        extra_artists=[
            AlbumArtist(
                id=artist.id,
                name=artist.name,
                alt_name=artist.anv or None,
                thumbnail_url=artist.thumbnail_url,
            )
            for artist in release.extraartists
        ],
        discogs_url=release.uri,
        thumbnail_url=primary_image.uri150 if primary_image else None,
        cover_image_url=primary_image.uri if primary_image else None,
        year=release.year,
        country=release.country,
        country_info=release.country_info,
        formats=[item.name for item in release.formats],
        labels=[item.name for item in release.labels],
        genres=release.genres,
        barcodes=[
            identifier.value
            for identifier in release.identifiers
            if identifier.type == "Barcode" and identifier.value
        ],
    )
