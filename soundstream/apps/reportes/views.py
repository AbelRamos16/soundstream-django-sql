"""
Modulo de Reportes (solo admin).

Centraliza los reportes analiticos de la plataforma. Son consultas de SOLO
LECTURA (agregaciones) sobre los datos reales de SQL Server. Cada reporte
arma una tabla generica (columnas + filas) y la renderiza con
`web/reporte_tabla.html`; el panel `/reportes/` los enlaza a todos.
"""

from django.db.models import Sum, Count
from django.shortcuts import render

from apps.catalogo.models import Artista, Album, Cancion
from apps.operacion.models import Reproduccion, Pago, Regalia, Suscripcion
from apps.usuarios.auth import admin_required
from apps.usuarios.models import Usuario, Playlist


@admin_required
def panel(request):
    """Tablero del modulo de reportes: resumen + accesos a cada reporte."""
    return render(request, 'web/reportes_panel.html', {
        'n_artistas': Artista.objects.count(),
        'n_albumes': Album.objects.count(),
        'n_canciones': Cancion.objects.count(),
        'n_usuarios': Usuario.objects.count(),
        'n_playlists': Playlist.objects.count(),
        'n_reproducciones': Reproduccion.objects.count(),
    })


def _tabla(request, titulo, columnas, filas, subtitulo=''):
    return render(request, 'web/reporte_tabla.html', {
        'titulo': titulo,
        'columnas': columnas,
        'filas': filas,
        'subtitulo': subtitulo,
    })


@admin_required
def top_canciones(request):
    qs = (Cancion.objects.select_related('album__artista')
          .order_by('-num_reproducciones')[:25])
    filas = [[c.titulo, c.album.artista.nombre, c.album.titulo, c.num_reproducciones]
             for c in qs]
    return _tabla(request, 'Top 25 canciones mas reproducidas',
                  ['Cancion', 'Artista', 'Album', 'Reproducciones'], filas)


@admin_required
def top_artistas(request):
    qs = (Artista.objects
          .annotate(plays=Sum('albumes__canciones__num_reproducciones'),
                    n_canciones=Count('albumes__canciones'))
          .filter(plays__gt=0)
          .order_by('-plays')[:25])
    filas = [[a.nombre, a.n_canciones, a.plays or 0] for a in qs]
    return _tabla(request, 'Top 25 artistas por reproducciones',
                  ['Artista', 'Canciones', 'Reproducciones'], filas)


@admin_required
def regalias_por_artista(request):
    qs = (Artista.objects
          .annotate(total=Sum('regalias__monto'), n=Count('regalias'))
          .filter(n__gt=0)
          .order_by('-total'))
    filas = [[a.nombre, a.n, '${:,.2f}'.format(a.total or 0)] for a in qs]
    total = Regalia.objects.aggregate(t=Sum('monto'))['t'] or 0
    return _tabla(request, 'Regalias por artista',
                  ['Artista', 'Registros', 'Monto acumulado'], filas,
                  subtitulo='Total acumulado: ${:,.2f}'.format(total))


@admin_required
def ingresos_por_plan(request):
    qs = (Pago.objects.filter(resultado='Aprobado')
          .values('suscripcion__tipo_plan')
          .annotate(total=Sum('monto'), n=Count('id_pago'))
          .order_by('-total'))
    filas = [[r['suscripcion__tipo_plan'] or '-', r['n'],
              '${:,.2f}'.format(r['total'] or 0)] for r in qs]
    total = (Pago.objects.filter(resultado='Aprobado')
             .aggregate(t=Sum('monto'))['t'] or 0)
    return _tabla(request, 'Ingresos por plan',
                  ['Plan', 'Pagos aprobados', 'Ingresos'], filas,
                  subtitulo='Ingresos totales (pagos aprobados): ${:,.2f}'.format(total))


@admin_required
def reproducciones_por_pais(request):
    qs = (Reproduccion.objects
          .values('pais_origen')
          .annotate(n=Count('id_reproduccion'))
          .order_by('-n'))
    filas = [[r['pais_origen'] or 'Desconocido', r['n']] for r in qs]
    return _tabla(request, 'Reproducciones por pais',
                  ['Pais', 'Reproducciones'], filas)


@admin_required
def suscripciones_resumen(request):
    qs = (Suscripcion.objects
          .values('tipo_plan', 'estado')
          .annotate(n=Count('id_suscripcion'))
          .order_by('tipo_plan', 'estado'))
    filas = [[r['tipo_plan'], r['estado'] or '-', r['n']] for r in qs]
    return _tabla(request, 'Suscripciones por plan y estado',
                  ['Plan', 'Estado', 'Cantidad'], filas)
