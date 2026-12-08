// Angel Jefferson Sanchez Ventura; Matricula: 2021-1816
// Cristopher Tomas Linares Peguero; Matricula: 2018-7017

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/core.dart';
import 'auth/profile_screen.dart';
import 'clients/clients_screen.dart';
import 'community/community_screen.dart';
import 'company/company_screen.dart';
import 'dashboard/dashboard_screen.dart';
import 'invoices/drafts_screen.dart';
import 'invoices/invoices_map_screen.dart';
import 'invoices/invoices_screen.dart';
import 'products/products_screen.dart';
import 'verifier/verifier_screen.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});
  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _i = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => context.read<CatalogosProvider>().load());
  }

  @override
  Widget build(BuildContext context) {
    final pages = <Widget>[
      const DashboardScreen(),
      const InvoicesScreen(),
      const ClientsScreen(),
      const ProductsScreen(),
      const MoreScreen(),
    ];
    return Scaffold(
      body: pages[_i],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _i,
        onDestinationSelected: (i) => setState(() => _i = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.dashboard_outlined), selectedIcon: Icon(Icons.dashboard), label: 'Inicio'),
          NavigationDestination(icon: Icon(Icons.receipt_long_outlined), selectedIcon: Icon(Icons.receipt_long), label: 'Facturas'),
          NavigationDestination(icon: Icon(Icons.people_outline), selectedIcon: Icon(Icons.people), label: 'Clientes'),
          NavigationDestination(icon: Icon(Icons.inventory_2_outlined), selectedIcon: Icon(Icons.inventory_2), label: 'Productos'),
          NavigationDestination(icon: Icon(Icons.menu), label: 'Más'),
        ],
      ),
    );
  }
}

class MoreScreen extends StatelessWidget {
  const MoreScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final u = context.watch<AuthProvider>().user;
    void go(Widget w) => Navigator.push(context, MaterialPageRoute(builder: (_) => w));
    Widget tile(IconData i, String t, Widget w) => ListTile(leading: Icon(i), title: Text(t), trailing: const Icon(Icons.chevron_right), onTap: () => go(w));
    return Scaffold(
      appBar: AppBar(title: const Text('Más')),
      body: ListView(children: [
        ListTile(
          leading: ClipOval(child: SizedBox(width: 44, height: 44, child: toS(u['foto_url']).isEmpty ? const Icon(Icons.person) : NetImage(toS(u['foto_url'])))),
          title: Text('${toS(u['nombre'])} ${toS(u['apellido'])}'),
          subtitle: Text(toS(u['correo'])),
          onTap: () => go(const ProfileScreen()),
        ),
        const Divider(),
        tile(Icons.qr_code_scanner, 'Verificar factura', const VerifierScreen()),
        tile(Icons.drafts_outlined, 'Borradores y proformas', const DraftsScreen()),
        tile(Icons.map_outlined, 'Mapa de facturas', const InvoicesMapScreen()),
        tile(Icons.business, 'Mi empresa', const CompanyScreen()),
        tile(Icons.groups_outlined, 'Comunidad (noticias, videos, foro, tasas)', const CommunityScreen()),
        tile(Icons.person_outline, 'Mi perfil', const ProfileScreen()),
      ]),
    );
  }
}
