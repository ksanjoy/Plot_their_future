import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

import '../core/theme/app_theme.dart';

const List<String> kIndianCities = [
  'Agra, Uttar Pradesh',
  'Ahmedabad, Gujarat',
  'Ajmer, Rajasthan',
  'Aligarh, Uttar Pradesh',
  'Allahabad (Prayagraj), Uttar Pradesh',
  'Alappuzha, Kerala',
  'Amaravati, Andhra Pradesh',
  'Amravati, Maharashtra',
  'Amritsar, Punjab',
  'Anand, Gujarat',
  'Anantapur, Andhra Pradesh',
  'Aurangabad, Maharashtra',
  'Ayodhya, Uttar Pradesh',
  'Bareilly, Uttar Pradesh',
  'Belagavi, Karnataka',
  'Bengaluru, Karnataka',
  'Bhavnagar, Gujarat',
  'Bhilai, Chhattisgarh',
  'Bhopal, Madhya Pradesh',
  'Bhubaneswar, Odisha',
  'Bikaner, Rajasthan',
  'Bilaspur, Chhattisgarh',
  'Bokaro, Jharkhand',
  'Chandigarh, Chandigarh',
  'Chennai, Tamil Nadu',
  'Chittoor, Andhra Pradesh',
  'Coimbatore, Tamil Nadu',
  'Cuttack, Odisha',
  'Darjeeling, West Bengal',
  'Dehradun, Uttarakhand',
  'Dhanbad, Jharkhand',
  'Dharwad, Karnataka',
  'Dibrugarh, Assam',
  'Durgapur, West Bengal',
  'Eluru, Andhra Pradesh',
  'Erode, Tamil Nadu',
  'Faridabad, Haryana',
  'Gandhinagar, Gujarat',
  'Gangtok, Sikkim',
  'Gaya, Bihar',
  'Ghaziabad, Uttar Pradesh',
  'Goa (Panaji), Goa',
  'Gorakhpur, Uttar Pradesh',
  'Guntur, Andhra Pradesh',
  'Gurugram, Haryana',
  'Guwahati, Assam',
  'Gwalior, Madhya Pradesh',
  'Haridwar, Uttarakhand',
  'Hisar, Haryana',
  'Hubballi, Karnataka',
  'Hyderabad, Telangana',
  'Imphal, Manipur',
  'Indore, Madhya Pradesh',
  'Itanagar, Arunachal Pradesh',
  'Jabalpur, Madhya Pradesh',
  'Jaipur, Rajasthan',
  'Jaisalmer, Rajasthan',
  'Jalandhar, Punjab',
  'Jalgaon, Maharashtra',
  'Jammu, Jammu & Kashmir',
  'Jamnagar, Gujarat',
  'Jamshedpur, Jharkhand',
  'Jhansi, Uttar Pradesh',
  'Jodhpur, Rajasthan',
  'Junagadh, Gujarat',
  'Kadapa, Andhra Pradesh',
  'Kakinada, Andhra Pradesh',
  'Kalyan, Maharashtra',
  'Kanchipuram, Tamil Nadu',
  'Kanpur, Uttar Pradesh',
  'Karimnagar, Telangana',
  'Karnal, Haryana',
  'Khammam, Telangana',
  'Kochi, Kerala',
  'Kolhapur, Maharashtra',
  'Kolkata, West Bengal',
  'Kollam, Kerala',
  'Kota, Rajasthan',
  'Kottayam, Kerala',
  'Kozhikode, Kerala',
  'Kurnool, Andhra Pradesh',
  'Lucknow, Uttar Pradesh',
  'Ludhiana, Punjab',
  'Madurai, Tamil Nadu',
  'Mangaluru, Karnataka',
  'Manipal, Karnataka',
  'Mathura, Uttar Pradesh',
  'Meerut, Uttar Pradesh',
  'Moradabad, Uttar Pradesh',
  'Mumbai, Maharashtra',
  'Mysuru, Karnataka',
  'Nagpur, Maharashtra',
  'Nainital, Uttarakhand',
  'Nanded, Maharashtra',
  'Nashik, Maharashtra',
  'Navi Mumbai, Maharashtra',
  'Nellore, Andhra Pradesh',
  'New Delhi, Delhi',
  'Nizamabad, Telangana',
  'Noida, Uttar Pradesh',
  'Ooty, Tamil Nadu',
  'Patiala, Punjab',
  'Patna, Bihar',
  'Puducherry, Puducherry',
  'Pune, Maharashtra',
  'Puri, Odisha',
  'Pushkar, Rajasthan',
  'Raipur, Chhattisgarh',
  'Rajahmundry, Andhra Pradesh',
  'Rajkot, Gujarat',
  'Ranchi, Jharkhand',
  'Rishikesh, Uttarakhand',
  'Rohtak, Haryana',
  'Rourkela, Odisha',
  'Salem, Tamil Nadu',
  'Secunderabad, Telangana',
  'Shillong, Meghalaya',
  'Shimla, Himachal Pradesh',
  'Siliguri, West Bengal',
  'Solapur, Maharashtra',
  'Srinagar, Jammu & Kashmir',
  'Surat, Gujarat',
  'Thane, Maharashtra',
  'Thanjavur, Tamil Nadu',
  'Thiruvananthapuram, Kerala',
  'Thrissur, Kerala',
  'Tiruchirappalli, Tamil Nadu',
  'Tirupati, Andhra Pradesh',
  'Udaipur, Rajasthan',
  'Ujjain, Madhya Pradesh',
  'Vadodara, Gujarat',
  'Varanasi, Uttar Pradesh',
  'Vellore, Tamil Nadu',
  'Vijayawada, Andhra Pradesh',
  'Visakhapatnam, Andhra Pradesh',
  'Warangal, Telangana',
];

Future<String?> showIndianCityPicker(BuildContext context, {String? initialCity}) {
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppTheme.palePine,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) => _IndianCityPickerSheet(initialCity: initialCity),
  );
}

class _IndianCityPickerSheet extends StatefulWidget {
  final String? initialCity;
  const _IndianCityPickerSheet({this.initialCity});

  @override
  State<_IndianCityPickerSheet> createState() => _IndianCityPickerSheetState();
}

class _IndianCityPickerSheetState extends State<_IndianCityPickerSheet> {
  final _search = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final q = _query.trim().toLowerCase();
    final filtered = q.isEmpty
        ? kIndianCities
        : kIndianCities.where((c) => c.toLowerCase().contains(q)).toList();

    return DraggableScrollableSheet(
      initialChildSize: 0.72,
      minChildSize: 0.45,
      maxChildSize: 0.92,
      expand: false,
      builder: (context, scrollController) => Column(
        children: [
          const SizedBox(height: 10),
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: AppTheme.deepBurgundy.withValues(alpha: 0.25),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 10),
            child: Row(
              children: [
                Text(
                  'Select City',
                  style: GoogleFonts.cinzel(fontSize: 18, fontWeight: FontWeight.bold, color: AppTheme.deepBurgundy),
                ),
                const Spacer(),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close_rounded, color: AppTheme.deepBurgundy),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: TextField(
              controller: _search,
              autofocus: true,
              style: GoogleFonts.outfit(color: AppTheme.deepBurgundy, fontSize: 14),
              onChanged: (v) => setState(() => _query = v),
              decoration: InputDecoration(
                hintText: 'Search Indian cities (e.g. Hyderabad, Jaipur)…',
                hintStyle: GoogleFonts.outfit(color: AppTheme.deepBurgundy.withValues(alpha: 0.5), fontSize: 13.5),
                prefixIcon: Icon(Icons.search_rounded, color: AppTheme.deepBurgundy.withValues(alpha: 0.7), size: 20),
                suffixIcon: _query.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear_rounded, size: 18),
                        onPressed: () {
                          _search.clear();
                          setState(() => _query = '');
                        },
                      )
                    : null,
                filled: true,
                fillColor: Colors.white,
                contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide(color: AppTheme.deepBurgundy.withValues(alpha: 0.2)),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide(color: AppTheme.deepBurgundy.withValues(alpha: 0.2)),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: AppTheme.deepBurgundy, width: 1.4),
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: filtered.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'No matching city found',
                            style: GoogleFonts.outfit(color: AppTheme.deepBurgundy.withValues(alpha: 0.7), fontWeight: FontWeight.w600),
                          ),
                          if (_query.trim().isNotEmpty) ...[
                            const SizedBox(height: 10),
                            OutlinedButton(
                              onPressed: () => Navigator.of(context).pop(_query.trim()),
                              child: Text('Use "${_query.trim()}"'),
                            ),
                          ],
                        ],
                      ),
                    ),
                  )
                : ListView.separated(
                    controller: scrollController,
                    padding: const EdgeInsets.fromLTRB(12, 4, 12, 24),
                    itemCount: filtered.length,
                    separatorBuilder: (_, __) => Divider(height: 1, color: AppTheme.deepBurgundy.withValues(alpha: 0.08)),
                    itemBuilder: (context, i) {
                      final city = filtered[i];
                      final selected = widget.initialCity == city;
                      return ListTile(
                        leading: Icon(
                          Icons.location_city_rounded,
                          size: 20,
                          color: selected ? AppTheme.deepBurgundy : AppTheme.deepBurgundy.withValues(alpha: 0.55),
                        ),
                        title: Text(
                          city,
                          style: GoogleFonts.outfit(
                            color: AppTheme.deepBurgundy,
                            fontWeight: selected ? FontWeight.bold : FontWeight.w500,
                            fontSize: 14.5,
                          ),
                        ),
                        trailing: selected ? const Icon(Icons.check_circle_rounded, color: AppTheme.deepBurgundy, size: 20) : null,
                        onTap: () => Navigator.of(context).pop(city),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
