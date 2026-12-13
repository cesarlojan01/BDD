from django.shortcuts import render

# Create your views here.
def inicio(request):
    torneos = Torneo.objects.all()  # Obtiene todos los registros de la tabla
    return render(request, 'core/inicio.html', {'torneos': torneos})