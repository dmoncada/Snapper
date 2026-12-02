"""Wikipedia extracts for Discogs releases and artists."""

import logging
from collections.abc import Callable

import httpx2
from fastapi import HTTPException
from markdownify import markdownify
from pydantic import ValidationError
from redis_fastapi import CacheBackend

from app.api.models import WikipediaExtract, WikipediaResponse
from app.core.cache import DAY, HOUR
from app.core.matching_wiki import select_album_page, select_artist_page
from app.providers.discogs.catalog import DiscogsCatalog
from app.providers.discogs.models import ArtistRequest, ReleaseRequest
from app.providers.wikipedia.client import WikipediaClient
from app.providers.wikipedia.models import SearchPage

logger = logging.getLogger(__name__)


async def get_album_wiki(
    album_id: int,
    discogs: DiscogsCatalog,
    wikipedia: WikipediaClient,
    cache: CacheBackend,
) -> WikipediaResponse:
    key = f"catalog:v4:wikipedia:release:{album_id}"
    cached = await cache.get(key)
    if cached is not None:
        try:
            return WikipediaResponse.model_validate(cached)
        except ValidationError:
            pass

    release = await discogs.get_release(ReleaseRequest(release_id=album_id))
    artist_name = release.artists[0].name if len(release.artists) == 1 else None

    extract = None
    if artist_name and artist_name.casefold() != "various":
        extract = await _lookup(
            wikipedia,
            f"{release.title} {artist_name}",
            lambda pages: select_album_page(pages, release.title, artist_name),
        )

    result = WikipediaResponse(summary=extract)
    ttl = 7 * DAY if extract else HOUR
    await cache.set(key, result.model_dump(mode="json"), ttl=ttl)
    return result


async def get_artist_wiki(
    artist_id: int,
    discogs: DiscogsCatalog,
    wikipedia: WikipediaClient,
    cache: CacheBackend,
) -> WikipediaResponse:
    key = f"catalog:v4:wikipedia:artist:{artist_id}"
    cached = await cache.get(key)
    if cached is not None:
        try:
            return WikipediaResponse.model_validate(cached)
        except ValidationError:
            pass

    artist = await discogs.get_artist(ArtistRequest(artist_id=artist_id))
    extract = None
    if artist.name and artist.name.casefold() != "various":
        extract = await _lookup(
            wikipedia,
            artist.name,
            lambda pages: select_artist_page(pages, artist.name),
        )

    result = WikipediaResponse(summary=extract)
    ttl = 7 * DAY if extract else HOUR
    await cache.set(key, result.model_dump(mode="json"), ttl=ttl)
    return result


async def _lookup(
    wikipedia: WikipediaClient,
    query: str,
    select_page: Callable[[list[SearchPage]], SearchPage | None],
) -> WikipediaExtract | None:
    try:
        pages = (await wikipedia.search(query)).pages
        return await _extract(wikipedia, select_page(pages))
    except (httpx2.HTTPError, ValidationError) as error:
        logger.warning("Wikipedia lookup failed for %r: %s", query, error)
        raise HTTPException(
            status_code=502, detail="Wikipedia information unavailable"
        ) from error


async def _extract(
    wikipedia: WikipediaClient, page: SearchPage | None
) -> WikipediaExtract | None:
    if page is None:
        return None

    summary = await wikipedia.summary(page.key)
    if summary is None or summary.type == "disambiguation" or not summary.extract:
        return None

    return WikipediaExtract(
        title=summary.title,
        extract=summary.extract,
        extract_markdown=(
            markdownify(summary.extract_html).strip()
            if summary.extract_html
            else summary.extract
        ),
        url=summary.content_urls.desktop.page,
    )
