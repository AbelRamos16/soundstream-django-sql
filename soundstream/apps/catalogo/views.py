"""
Vistas de Catalogo:
- Publicas: detalle de artista/album y registro de reproduccion.
- Panel admin (solo rol 'admin'): CRUD de Artista, Album y Cancion.
"""

from datetime import time

from django.contrib import messages
from django.db import IntegrityError, DatabaseError
from django.db.models import Q
from django.http import JsonResponse
from django.shortcuts import get_object_or_404, redirect, render
from django.utils import timezone
from django.views.decorators.http import require_http_methods

from apps.common.db import sp_exec, sp_scalar
from apps.usuarios.auth import get_usuario, admin_required
from .deezer import buscar_track
from .forms import ArtistaForm, AlbumForm, CancionForm
from .models import Artista, Album, Cancion


# ----------------------------------------------------------------------------
# Vistas publicas
# ----------------------------------------------------------------------------
def detalle_artista(request, pk):
    artista = get_object_or_404(Artista.objects.select_related('discografica'), pk=pk)
    albumes = artista.albumes.prefetch_related('canciones')
    return render(request, 'web/artista_detalle.html', {
        'artista': artista,
        'albumes': albumes,
    })


def detalle_album(request, pk):
    album = get_object_or_404(Album.objects.select_related('artista'), pk=pk)
    canciones = album.canciones.all()
    return render(request, 'web/album_detalle.html', {
        'album': album,
        'canciones': canciones,
    })


@require_http_methods(['POST'])
def reproducir_cancion(request, pk):
    """CRUD via stored procedures: incrementa numReproducciones e inserta una
    Reproduccion real. Las escrituras pasan por objetos programables."""
    usuario = get_usuario(request)
    if usuario is None:
        return JsonResponse({'ok': False, 'error': 'login'}, status=401)

    cancion = get_object_or_404(Cancion, pk=pk)

    sp_exec('[Catalogo].[usp_Cancion_IncrementarReproducciones]', [cancion.pk])
    sp_exec('[Operacion].[usp_Reproduccion_Insert]', [
        timezone.now().replace(tzinfo=None),
        cancion.duracion or time(0, 3, 0),
        usuario.pais or 'Ecuador',
        usuario.pk,
        cancion.pk,
    ])

    return JsonResponse({
        'ok': True,
        'cancion': cancion.titulo,
        'reproducciones': (cancion.num_reproducciones or 0) + 1,
    })


def preview_cancion(request, pk):
    """Resuelve la preview de Deezer EN VIVO al momento de reproducir.

    Las URLs de preview de Deezer caducan, asi que en cada play se pide una
    fresca y se cachea en la BD. Asi la cancion siempre se puede reproducir.
    Si no hay internet o Deezer no responde, cae a la preview ya guardada.
    """
    cancion = get_object_or_404(
        Cancion.objects.select_related('album__artista'), pk=pk)

    track = buscar_track(cancion.titulo, cancion.album.artista.nombre)
    preview = (track or {}).get('preview')

    if preview:
        nueva_duracion = None
        segundos = int((track.get('duration') or 0))
        if 0 < segundos < 3600:
            nueva_duracion = time(0, segundos // 60, segundos % 60)
        sp_exec('[Catalogo].[usp_Cancion_ActualizarPreview]',
                [cancion.pk, preview, nueva_duracion])
    else:
        # Sin internet / sin coincidencia: usar lo que ya estaba guardado.
        preview = cancion.preview or ''

    return JsonResponse({
        'ok': bool(preview),
        'preview': preview,
        'cancion': cancion.titulo,
    })


# ----------------------------------------------------------------------------
# Panel de administracion (solo admin)
# ----------------------------------------------------------------------------
@admin_required
def gestion_panel(request):
    return render(request, 'web/gestion_panel.html', {
        'n_artistas': Artista.objects.count(),
        'n_albumes': Album.objects.count(),
        'n_canciones': Cancion.objects.count(),
    })


@admin_required
def gestion_artistas(request):
    q = request.GET.get('q', '').strip()
    artistas = Artista.objects.select_related('discografica')
    if q:
        artistas = artistas.filter(
            Q(nombre__icontains=q) | Q(discografica__nombre__icontains=q))
    filas = [{
        'pk': a.id_artista,
        'campos': [a.nombre, a.discografica.nombre if a.discografica else '-',
                   a.albumes.count()],
    } for a in artistas]
    return render(request, 'web/gestion_lista.html', {
        'titulo': 'Artistas', 'singular': 'artista', 'q': q,
        'columnas': ['Nombre', 'Discografica', 'Albumes'],
        'filas': filas,
        'url_nuevo': 'catalogo:artista_nuevo',
        'url_editar': 'catalogo:artista_editar',
        'url_eliminar': 'catalogo:artista_eliminar',
    })


@admin_required
def artista_form(request, pk=None):
    instancia = get_object_or_404(Artista, pk=pk) if pk else None
    if request.method == 'POST':
        form = ArtistaForm(request.POST, instance=instancia)
        if form.is_valid():
            d = form.cleaned_data
            datos = [d['nombre'], d['biografia'] or None, d['foto'] or None,
                     d['discografica'].pk]
            if instancia:
                sp_exec('[Catalogo].[usp_Artista_Update]', [instancia.pk] + datos)
            else:
                sp_scalar('[Catalogo].[usp_Artista_Insert]', datos)
            messages.success(request, 'Artista guardado correctamente.')
            return redirect('catalogo:gestion_artistas')
    else:
        form = ArtistaForm(instance=instancia)
    return render(request, 'web/gestion_form.html', {
        'form': form, 'titulo': 'artista', 'es_edicion': instancia is not None,
        'url_volver': 'catalogo:gestion_artistas',
    })


@admin_required
@require_http_methods(['POST'])
def artista_eliminar(request, pk):
    get_object_or_404(Artista, pk=pk)
    try:
        sp_exec('[Catalogo].[usp_Artista_Delete]', [pk])
        messages.success(request, 'Artista eliminado.')
    except (IntegrityError, DatabaseError):
        messages.error(request, 'No se puede eliminar: el artista tiene albumes u otros datos asociados.')
    return redirect('catalogo:gestion_artistas')


@admin_required
def gestion_albumes(request):
    q = request.GET.get('q', '').strip()
    albumes = Album.objects.select_related('artista')
    if q:
        albumes = albumes.filter(
            Q(titulo__icontains=q) | Q(artista__nombre__icontains=q))
    filas = [{
        'pk': al.id_album,
        'campos': [al.titulo, al.artista.nombre, al.anio, al.canciones.count()],
    } for al in albumes]
    return render(request, 'web/gestion_lista.html', {
        'titulo': 'Albumes', 'singular': 'album', 'q': q,
        'columnas': ['Titulo', 'Artista', 'Anio', 'Canciones'],
        'filas': filas,
        'url_nuevo': 'catalogo:album_nuevo',
        'url_editar': 'catalogo:album_editar',
        'url_eliminar': 'catalogo:album_eliminar',
    })


@admin_required
def album_form(request, pk=None):
    instancia = get_object_or_404(Album, pk=pk) if pk else None
    if request.method == 'POST':
        form = AlbumForm(request.POST, instance=instancia)
        if form.is_valid():
            d = form.cleaned_data
            datos = [d['titulo'], d['fecha_lanzamiento'], d['portada'] or None,
                     d['artista'].pk]
            if instancia:
                sp_exec('[Catalogo].[usp_Album_Update]', [instancia.pk] + datos)
            else:
                sp_scalar('[Catalogo].[usp_Album_Insert]', datos)
            messages.success(request, 'Album guardado correctamente.')
            return redirect('catalogo:gestion_albumes')
    else:
        form = AlbumForm(instance=instancia)
    return render(request, 'web/gestion_form.html', {
        'form': form, 'titulo': 'album', 'es_edicion': instancia is not None,
        'url_volver': 'catalogo:gestion_albumes',
    })


@admin_required
@require_http_methods(['POST'])
def album_eliminar(request, pk):
    get_object_or_404(Album, pk=pk)
    try:
        sp_exec('[Catalogo].[usp_Album_Delete]', [pk])
        messages.success(request, 'Album eliminado.')
    except (IntegrityError, DatabaseError):
        messages.error(request, 'No se puede eliminar: el album tiene canciones asociadas.')
    return redirect('catalogo:gestion_albumes')


@admin_required
def gestion_canciones(request):
    q = request.GET.get('q', '').strip()
    canciones = Cancion.objects.select_related('album__artista')
    if q:
        canciones = canciones.filter(
            Q(titulo__icontains=q) | Q(album__titulo__icontains=q)
            | Q(album__artista__nombre__icontains=q))
    canciones = canciones[:200]
    filas = [{
        'pk': c.id_cancion,
        'campos': [c.titulo, c.album.titulo, c.album.artista.nombre,
                   c.calidad_audio, c.num_reproducciones],
    } for c in canciones]
    return render(request, 'web/gestion_lista.html', {
        'titulo': 'Canciones', 'singular': 'cancion', 'q': q,
        'columnas': ['Titulo', 'Album', 'Artista', 'Calidad', 'Reproducciones'],
        'filas': filas,
        'url_nuevo': 'catalogo:cancion_nuevo',
        'url_editar': 'catalogo:cancion_editar',
        'url_eliminar': 'catalogo:cancion_eliminar',
    })


@admin_required
def cancion_form(request, pk=None):
    instancia = get_object_or_404(Cancion, pk=pk) if pk else None
    if request.method == 'POST':
        form = CancionForm(request.POST, instance=instancia)
        if form.is_valid():
            d = form.cleaned_data
            if instancia:
                sp_exec('[Catalogo].[usp_Cancion_Update]', [
                    instancia.pk, d['titulo'], d['duracion'],
                    d['calidad_audio'], d['album'].pk])
            else:
                sp_scalar('[Catalogo].[usp_Cancion_Insert]', [
                    d['titulo'], d['duracion'], d['calidad_audio'],
                    0, None, d['album'].pk])
            messages.success(request, 'Cancion guardada correctamente.')
            return redirect('catalogo:gestion_canciones')
    else:
        form = CancionForm(instance=instancia)
    return render(request, 'web/gestion_form.html', {
        'form': form, 'titulo': 'cancion', 'es_edicion': instancia is not None,
        'url_volver': 'catalogo:gestion_canciones',
    })


@admin_required
@require_http_methods(['POST'])
def cancion_eliminar(request, pk):
    get_object_or_404(Cancion, pk=pk)
    try:
        sp_exec('[Catalogo].[usp_Cancion_Delete]', [pk])
        messages.success(request, 'Cancion eliminada.')
    except (IntegrityError, DatabaseError):
        messages.error(request, 'No se puede eliminar: la cancion tiene reproducciones u otros datos asociados.')
    return redirect('catalogo:gestion_canciones')
