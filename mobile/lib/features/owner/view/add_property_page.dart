import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:dio/dio.dart' show FormData, MultipartFile;
import '../../../core/network/dio_client.dart';
import '../../../core/network/endpoints.dart';
import '../../../core/navigation/auth_required.dart';

class AddPropertyPage extends StatefulWidget {
  final dynamic property;
  const AddPropertyPage({super.key, this.property});

  @override
  State<AddPropertyPage> createState() => _AddPropertyPageState();
}

class _AddPropertyPageState extends State<AddPropertyPage> {
  final _formKey = GlobalKey<FormState>();
  final _titleCtl = TextEditingController();
  final _priceCtl = TextEditingController();
  final _bedCtl = TextEditingController(text: '0');
  final _bathCtl = TextEditingController(text: '0');
  final _areaCtl = TextEditingController(text: '0');
  final _addressCtl = TextEditingController();
  final _latCtl = TextEditingController();
  final _lngCtl = TextEditingController();
  XFile? _coverFile;
  final List<XFile> _imageFiles = [];
  bool _pickingImage = false;
  bool _isForSale = false;
  bool _isForRent = false;
  bool _isPublished = false;
  bool _submitting = false;

  @override
  void dispose() {
    _titleCtl.dispose();
    _priceCtl.dispose();
    _bedCtl.dispose();
    _bathCtl.dispose();
    _areaCtl.dispose();
    _addressCtl.dispose();
    _latCtl.dispose();
    _lngCtl.dispose();
    super.dispose();
  }

  Future<void> _pickCover() async {
    if (_pickingImage) return;
    _pickingImage = true;
    try {
      final p = ImagePicker();
      final f =
          await p.pickImage(source: ImageSource.gallery, imageQuality: 80);
      if (f != null) setState(() => _coverFile = f);
    } finally {
      _pickingImage = false;
    }
  }

  Future<void> _pickImages() async {
    if (_pickingImage) return;
    _pickingImage = true;
    try {
      final p = ImagePicker();
      final imgs = await p.pickMultiImage(imageQuality: 80);
      if (imgs.isNotEmpty) {
        setState(() => _imageFiles.addAll(imgs));
      }
    } finally {
      _pickingImage = false;
    }
  }

  Future<void> _openMapPicker() async {
    final lat = double.tryParse(_latCtl.text) ?? 0.0;
    final lng = double.tryParse(_lngCtl.text) ?? 0.0;
    final res = await Navigator.of(context).push<Map<String, double>>(
      MaterialPageRoute(
        builder: (_) => _MapPickerPage(initialLat: lat, initialLng: lng),
      ),
    );
    if (res != null) {
      setState(() {
        _latCtl.text = res['lat']!.toString();
        _lngCtl.text = res['lng']!.toString();
      });
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final p = widget.property;
    if (p != null) {
      _titleCtl.text = p.title ?? '';
      _addressCtl.text = p.exactAddress ?? '';
      if (p.latitude != null) _latCtl.text = p.latitude.toString();
      if (p.longitude != null) _lngCtl.text = p.longitude.toString();
      _bedCtl.text = p.bedrooms.toString();
      _bathCtl.text = p.bathrooms.toString();
      _areaCtl.text = p.areaSqm.toString();
      _isForSale = p.isForSale;
      _isForRent = p.isForRent;
      _isPublished = p.isPublished;
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _submitting = true);
    final data = <String, dynamic>{
      'title': _titleCtl.text.trim(),
      'description': '',
      'is_for_sale': _isForSale,
      'is_for_rent': _isForRent,
      'sale_price':
          _isForSale && _priceCtl.text.isNotEmpty ? _priceCtl.text : null,
      'rent_price':
          _isForRent && _priceCtl.text.isNotEmpty ? _priceCtl.text : null,
      'bedrooms': int.tryParse(_bedCtl.text) ?? 0,
      'bathrooms': int.tryParse(_bathCtl.text) ?? 0,
      'area_sqm': int.tryParse(_areaCtl.text) ?? 0,
      'exact_address': _addressCtl.text.trim(),
      'latitude': _latCtl.text.isEmpty ? null : double.tryParse(_latCtl.text),
      'longitude': _lngCtl.text.isEmpty ? null : double.tryParse(_lngCtl.text),
      'is_published': _isPublished,
    };

    try {
      final isEdit = widget.property != null;
      Future<dynamic> action() {
        if (isEdit) {
          final id = widget.property.id;
          return DioClient.instance.dio
              .patch('${Api.listings}$id/', data: data);
        }
        return DioClient.instance.dio.post(Api.listings, data: data);
      }

      final res = await authRequired(
        context,
        action,
        returnTo: '/owner/my-properties',
        snackbar: 'Please sign in to add a property',
      );

      if (res != null) {
        final createdId = isEdit ? widget.property.id : res.data['id'];

        // Upload other images
        for (final f in _imageFiles) {
          try {
            final form = FormData.fromMap({
              'image': await MultipartFile.fromFile(f.path, filename: f.name),
            });
            await DioClient.instance.dio
                .post('${Api.listings}$createdId/add_image/', data: form);
          } catch (e) {
            // ignore individual image upload errors
          }
        }

        // Upload cover and set cover
        if (_coverFile != null) {
          try {
            final form = FormData.fromMap({
              'image': await MultipartFile.fromFile(_coverFile!.path,
                  filename: _coverFile!.name),
            });
            final r = await DioClient.instance.dio
                .post('${Api.listings}$createdId/add_image/', data: form);
            final imgId = r.data['id'];
            await DioClient.instance.dio.post(
                '${Api.listings}$createdId/set_cover/',
                data: {'image_id': imgId});
          } catch (e) {
            // ignore
          }
        }

        if (mounted) {
          ScaffoldMessenger.of(context)
              .showSnackBar(const SnackBar(content: Text('Property saved')));
          Navigator.of(context).pop(true);
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Save failed: $e')));
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Add Property')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextFormField(
                  controller: _titleCtl,
                  decoration: const InputDecoration(labelText: 'Title'),
                  validator: (v) =>
                      v == null || v.trim().isEmpty ? 'Required' : null),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                      child: CheckboxListTile(
                          value: _isForSale,
                          onChanged: (v) =>
                              setState(() => _isForSale = v ?? false),
                          title: const Text('For sale'),
                          controlAffinity: ListTileControlAffinity.leading,
                          dense: true)),
                  const SizedBox(width: 8),
                  Expanded(
                      child: CheckboxListTile(
                          value: _isForRent,
                          onChanged: (v) =>
                              setState(() => _isForRent = v ?? false),
                          title: const Text('For rent'),
                          controlAffinity: ListTileControlAffinity.leading,
                          dense: true)),
                ],
              ),
              const SizedBox(height: 8),
              TextFormField(
                  controller: _priceCtl,
                  decoration: const InputDecoration(labelText: 'Price'),
                  keyboardType: TextInputType.number),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                      child: TextFormField(
                          controller: _bedCtl,
                          decoration:
                              const InputDecoration(labelText: 'Bedrooms'),
                          keyboardType: TextInputType.number)),
                  const SizedBox(width: 8),
                  Expanded(
                      child: TextFormField(
                          controller: _bathCtl,
                          decoration:
                              const InputDecoration(labelText: 'Bathrooms'),
                          keyboardType: TextInputType.number)),
                ],
              ),
              const SizedBox(height: 8),
              TextFormField(
                  controller: _areaCtl,
                  decoration: const InputDecoration(labelText: 'Area (sqm)'),
                  keyboardType: TextInputType.number),
              const SizedBox(height: 8),
              TextFormField(
                  controller: _addressCtl,
                  decoration:
                      const InputDecoration(labelText: 'Exact address')),
              const SizedBox(height: 8),
              Row(children: [
                Expanded(
                    child: TextFormField(
                        controller: _latCtl,
                        decoration:
                            const InputDecoration(labelText: 'Latitude'),
                        keyboardType:
                            TextInputType.numberWithOptions(decimal: true))),
                const SizedBox(width: 8),
                Expanded(
                    child: TextFormField(
                        controller: _lngCtl,
                        decoration:
                            const InputDecoration(labelText: 'Longitude'),
                        keyboardType:
                            TextInputType.numberWithOptions(decimal: true))),
                IconButton(
                  icon: const Icon(Icons.map),
                  tooltip: 'Pick on map',
                  onPressed: _openMapPicker,
                ),
              ]),
              const SizedBox(height: 12),
              const SizedBox(height: 8),
              Text('Cover image'),
              const SizedBox(height: 6),
              Row(children: [
                if (_coverFile != null)
                  Image.file(File(_coverFile!.path),
                      width: 96, height: 64, fit: BoxFit.cover)
                else
                  const SizedBox(
                      width: 96, height: 64, child: Icon(Icons.photo)),
                const SizedBox(width: 8),
                ElevatedButton.icon(
                    onPressed: _pickCover,
                    icon: const Icon(Icons.photo_camera),
                    label: const Text('Select')),
              ]),
              const SizedBox(height: 12),
              Text('Other images'),
              const SizedBox(height: 6),
              Row(children: [
                ElevatedButton.icon(
                    onPressed: _pickImages,
                    icon: const Icon(Icons.photo_library),
                    label: const Text('Pick images')),
                const SizedBox(width: 8),
                Text('${_imageFiles.length} selected')
              ]),
              SwitchListTile(
                  value: _isPublished,
                  onChanged: (v) => setState(() => _isPublished = v),
                  title: const Text('Publish now')),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _submitting ? null : _submit,
                  child: _submitting
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2))
                      : Text(widget.property != null ? 'Save' : 'Create'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MapPickerPage extends StatefulWidget {
  final double initialLat;
  final double initialLng;
  const _MapPickerPage({required this.initialLat, required this.initialLng});

  @override
  State<_MapPickerPage> createState() => _MapPickerPageState();
}

class _MapPickerPageState extends State<_MapPickerPage> {
  late double lat;
  late double lng;
  int zoom = 12;

  @override
  void initState() {
    super.initState();
    lat = widget.initialLat;
    lng = widget.initialLng;
  }

  String _tileUrlFor(double lat, double lon, int z) {
    final latRad = lat * math.pi / 180.0;
    final n = math.pow(2, z).toDouble();
    final xTile = ((lon + 180.0) / 360.0 * n).floor();
    final yTile =
        ((1.0 - (math.log(math.tan(latRad) + 1 / math.cos(latRad)) / math.pi)) /
                2.0 *
                n)
            .floor();
    return 'https://tile.openstreetmap.org/$z/$xTile/$yTile.png';
  }

  void _move(double dLat, double dLng) {
    setState(() {
      lat = (lat + dLat).clamp(-85.0, 85.0);
      lng = (lng + dLng + 180.0) % 360.0 - 180.0;
    });
  }

  @override
  Widget build(BuildContext context) {
    final url = _tileUrlFor(lat, lng, zoom);
    final step = 0.005 * math.pow(2, (12 - zoom)).toDouble();
    return Scaffold(
      appBar: AppBar(title: const Text('Pick location')),
      body: Column(children: [
        Expanded(
          child: Stack(fit: StackFit.expand, children: [
            Image.network(url, fit: BoxFit.cover),
            const Center(
                child: Icon(Icons.location_pin, size: 48, color: Colors.red)),
          ]),
        ),
        Padding(
          padding: const EdgeInsets.all(8.0),
          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            IconButton(
                onPressed: () => setState(() => zoom = (zoom - 1).clamp(1, 19)),
                icon: const Icon(Icons.remove)),
            Text('Zoom $zoom'),
            IconButton(
                onPressed: () => setState(() => zoom = (zoom + 1).clamp(1, 19)),
                icon: const Icon(Icons.add)),
            const SizedBox(width: 12),
            IconButton(
                onPressed: () => _move(step, 0),
                icon: const Icon(Icons.arrow_upward)),
            IconButton(
                onPressed: () => _move(-step, 0),
                icon: const Icon(Icons.arrow_downward)),
            IconButton(
                onPressed: () => _move(0, -step),
                icon: const Icon(Icons.arrow_back)),
            IconButton(
                onPressed: () => _move(0, step),
                icon: const Icon(Icons.arrow_forward)),
          ]),
        ),
        Padding(
          padding: const EdgeInsets.all(8.0),
          child: Row(children: [
            Expanded(
                child: Text(
                    'Lat: ${lat.toStringAsFixed(6)}  Lng: ${lng.toStringAsFixed(6)}')),
            ElevatedButton(
              onPressed: () =>
                  Navigator.of(context).pop({'lat': lat, 'lng': lng}),
              child: const Text('Set location'),
            )
          ]),
        )
      ]),
    );
  }
}
