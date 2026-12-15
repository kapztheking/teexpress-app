import 'package:material_ui/material_ui.dart';

import 'links.dart';
import 'models.dart';
import 'theme.dart';
import 'widgets.dart';

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Brand.paper,
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 28),
        children: [
          const SafeArea(
            bottom: false,
            child: Padding(
              padding: EdgeInsets.only(top: 12, bottom: 8),
              child: ShopLogo(height: 36),
            ),
          ),
          const Text(
            'Custom printing, done properly.',
            style: TextStyle(fontSize: 28, height: 1.15, fontWeight: FontWeight.w700, letterSpacing: -0.4),
          ),
          const SizedBox(height: 10),
          const Text(
            'Tee Xpress prints tees, hoodies and sweatshirts in Leicester for one-off gifts, team kits and business orders. There is no minimum order.',
            style: TextStyle(fontSize: 16, height: 1.45, color: Brand.ink),
          ),
          const SizedBox(height: 18),
          const _InfoCard(
            icon: Icons.print_outlined,
            title: 'Printing',
            body: 'DTF, direct-to-garment on a Kornit Atlas, embroidery and screen printing. Bring your own artwork or start from a blank.',
          ),
          const _InfoCard(
            icon: Icons.schedule,
            title: '3–5 day turnaround',
            body: 'Most orders are printed and on the way in 3 to 5 days. Express shipping is available when you check out on the website.',
          ),
          const _InfoCard(
            icon: Icons.storefront_outlined,
            title: 'Collect in Leicester',
            body: '24 Mandervell Road, Oadby, Leicester, LE2 5LQ. Monday to Friday.',
          ),
          const SizedBox(height: 8),
          _LinkRow(icon: Icons.language, label: 'teexpress.co.uk', onTap: () => openInApp(shopOrigin)),
          _LinkRow(icon: Icons.mail_outline, label: 'info@teexpress.co.uk', onTap: () => openExternal('mailto:info@teexpress.co.uk')),
          _LinkRow(icon: Icons.phone_outlined, label: '07840 459909', onTap: () => openExternal('tel:+447840459909')),
          _LinkRow(icon: Icons.phone_outlined, label: '0116 507 7702', onTap: () => openExternal('tel:+441165077702')),
          const SizedBox(height: 16),
          PrimaryButton(label: 'Get a custom quote', onPressed: () => openInApp(contactPageUrl)),
          const SizedBox(height: 10),
          OutlinedButton(
            onPressed: () => openInApp(shopOrigin),
            style: OutlinedButton.styleFrom(
              foregroundColor: Brand.ink,
              minimumSize: const Size.fromHeight(52),
              side: const BorderSide(color: Brand.line),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            ),
            child: const Text('Visit the website', style: TextStyle(fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({required this.icon, required this.title, required this.body});

  final IconData icon;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Brand.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Brand.line),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(color: Brand.cream, borderRadius: BorderRadius.circular(10)),
            child: Icon(icon, size: 20, color: Brand.ink),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                const SizedBox(height: 4),
                Text(body, style: const TextStyle(height: 1.4, color: Brand.ink)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _LinkRow extends StatelessWidget {
  const _LinkRow({required this.icon, required this.label, required this.onTap});

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(icon, color: Brand.ink),
      title: Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
      trailing: const Icon(Icons.chevron_right),
      onTap: onTap,
    );
  }
}
