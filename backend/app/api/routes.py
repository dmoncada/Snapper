from typing import Annotated

from fastapi import APIRouter, Path, Query
from redis_fastapi import CacheBackendDep

from app.api.deps import DiscogsClientDep, ItunesClientDep, WikipediaClientDep
from app.api.handlers.albums import get_album, search_candidates
from app.api.handlers.tracks import resolve_tracks
from app.api.handlers.wiki import get_album_wiki, get_artist_wiki
from app.api.models import (
    AlbumDetailResponse,
    AlbumSearchRequest,
    AlbumSearchResult,
    AlbumTracksResponse,
    NonEmptyStr,
    WikipediaResponse,
)
from app.providers.discogs.models import SearchRequest

router = APIRouter()


@router.get("/search")
async def search_albums(
    params: Annotated[AlbumSearchRequest, Query()],
    discogs: DiscogsClientDep,
) -> list[AlbumSearchResult]:
    request = SearchRequest.model_validate(
        {
            "q": params.term,
            "barcode": params.barcode,
            "per_page": params.limit,
            "type": "release",
        }
    )

    return await search_candidates(request, discogs)


@router.get("/albums/{id}")
async def get_album_by_id(
    id: Annotated[int, Path(gt=0)],
    discogs: DiscogsClientDep,
) -> AlbumDetailResponse:
    return await get_album(id, discogs)


@router.get("/albums/{id}/tracks")
async def get_tracks(
    id: Annotated[int, Path(gt=0)],
    discogs: DiscogsClientDep,
    itunes: ItunesClientDep,
    cache: CacheBackendDep,
    barcode: Annotated[NonEmptyStr | None, Query()] = None,
) -> AlbumTracksResponse:
    return await resolve_tracks(id, barcode, discogs, itunes, cache)


@router.get("/albums/{id}/wiki")
async def get_wiki(
    id: Annotated[int, Path(gt=0)],
    discogs: DiscogsClientDep,
    wikipedia: WikipediaClientDep,
    cache: CacheBackendDep,
) -> WikipediaResponse:
    return await get_album_wiki(id, discogs, wikipedia, cache)


@router.get("/artists/{id}/wiki")
async def get_artist_wiki_by_id(
    id: Annotated[int, Path(gt=0)],
    discogs: DiscogsClientDep,
    wikipedia: WikipediaClientDep,
    cache: CacheBackendDep,
) -> WikipediaResponse:
    return await get_artist_wiki(id, discogs, wikipedia, cache)
