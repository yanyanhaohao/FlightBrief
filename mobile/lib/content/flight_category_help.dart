import 'package:flutter/material.dart';

import '../l10n/app_strings.dart';

/// FAA Flight Category reference (AWC fltCat), shown on demand.
class FlightCategoryHelp {
  static void show(BuildContext context) {
    final l = L10n.of(context);
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l.isEn ? 'Flight category (FAA)' : '飞行类别说明（美国 FAA）'),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l.isEn
                    ? 'Raw METAR does not contain VFR/IFR labels. AviationWeather.gov derives fltCat from visibility and cloud base. The worse of the two applies.'
                    : 'METAR 原文不含 VFR/IFR 等字样；AviationWeather.gov 根据能见度与云底高计算后，在 fltCat 字段返回下列类别。取能见度与云底中更差的一项定级。',
                style: Theme.of(ctx).textTheme.bodyMedium?.copyWith(color: Colors.black54),
              ),
              const SizedBox(height: 16),
              _section(
                l,
                'VFR',
                l.isEn ? 'Visual' : '目视条件',
                l.isEn
                    ? 'Visibility > 5 SM, ceiling > 3000 ft. Generally suitable for VFR.'
                    : '能见度 > 5 海里，云底 > 3000 英尺。天气较好，一般可按目视运行。',
              ),
              _section(
                l,
                'MVFR',
                l.isEn ? 'Marginal VFR' : '边缘目视',
                l.isEn
                    ? 'Visibility 3–5 SM, or ceiling 1000–3000 ft. VFR possible with reduced margins.'
                    : '能见度 3–5 海里，或云底 1000–3000 英尺。能目视但余量不大，需更谨慎。',
              ),
              _section(
                l,
                'IFR',
                l.isEn ? 'Instrument' : '仪表条件',
                l.isEn
                    ? 'Visibility 1–2 SM, or ceiling 500–999 ft. Low cloud/visibility; IFR typically required.'
                    : '能见度 1–2 海里，或云底 500–999 英尺。低云/低能见度，通常需按仪表运行。',
              ),
              _section(
                l,
                'LIFR',
                l.isEn ? 'Low IFR' : '低仪表',
                l.isEn
                    ? 'Visibility < 1 SM, or ceiling < 500 ft. Worst category.'
                    : '能见度 < 1 海里，或云底 < 500 英尺。天气最差一档。',
              ),
              const SizedBox(height: 8),
              Text(
                l.isEn
                    ? 'Note: FAA categories are not global; China operations follow CAAC rules and report elements.'
                    : '说明：这是美国 FAA 标准，并非全球统一；中国运行仍以 CAAC 规章与报文要素为准。',
                style: Theme.of(ctx).textTheme.bodySmall?.copyWith(color: Colors.black45),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(l.isEn ? 'OK' : '知道了')),
        ],
      ),
    );
  }

  static Widget _section(AppStrings l, String code, String title, String body) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('$code · $title', style: const TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(height: 4),
          Text(body),
        ],
      ),
    );
  }
}
