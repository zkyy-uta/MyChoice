/// Default criteria and the default priority split for every subcategory.
///
/// Create Decision uses these values when the user picks a subcategory. The
/// template migration `20261212000000_decision_explanation_templates.sql` uses
/// the same priorities as its template signatures, so the two must stay in
/// sync. `test/template_signature_test.dart` checks that.
class SubcategoryDefaults {
  SubcategoryDefaults._();

  /// Criteria that are selected by default for each subcategory.
  static const Map<String, List<String>> criteriaBySubcategory = {
    'Laptop': ['Price', 'RAM', 'Storage', 'Processor', 'Battery', 'Weight'],
    'Smartphone': ['Price', 'RAM', 'Storage', 'Battery', 'Camera', 'Display'],
    'Tablet': ['Price', 'RAM', 'Storage', 'Battery', 'Screen Size'],
    'Monitor': ['Price', 'Screen Size', 'Refresh Rate', 'Resolution', 'Panel'],
    'Gaming PC': ['Price', 'RAM', 'Storage', 'GPU', 'CPU Score'],
    'Processor': ['Price', 'Cores', 'Threads', 'Base Clock', 'TDP'],
    'Graphics Card': ['Price', 'VRAM', 'CUDA Cores', 'Boost Clock', 'TDP'],
    'Course': ['Price', 'Rating', 'Duration', 'Instructor Experience'],
    'Certification': [
      'Price',
      'Industry Recognition',
      'Validity',
      'Preparation Time',
    ],
    'Bootcamp': ['Price', 'Rating', 'Duration', 'Job Placement'],
    'University': [
      'Price',
      'Campus Safety',
      'Student Satisfaction',
      'Job Placement Rate',
    ],
    'Training Program': ['Price', 'Rating', 'Duration', 'Curriculum Quality'],
    'Dress': ['Price', 'Style', 'Material', 'Comfort', 'Durability'],
    'Shoes': ['Price', 'Rating', 'Comfort', 'Weight', 'Durability'],
    'Accessories': ['Price', 'Material', 'Style', 'Durability'],
    'Bags': ['Price', 'Rating', 'Capacity', 'Weight', 'Durability'],
    'Jewelry': ['Price', 'Material', 'Style', 'Durability'],
    'Outerwear': [
      'Price',
      'Warmth',
      'Water Resistance',
      'Material',
      'Durability',
    ],
  };

  /// Default priority split (percent) for the criteria above. Each set adds up
  /// to 100.
  static const Map<String, Map<String, double>> prioritiesBySubcategory = {
    'Laptop': {
      'Price': 25,
      'RAM': 20,
      'Storage': 20,
      'Processor': 20,
      'Battery': 10,
      'Weight': 5,
    },
    'Smartphone': {
      'Price': 25,
      'RAM': 15,
      'Storage': 15,
      'Battery': 20,
      'Camera': 15,
      'Display': 10,
    },
    'Tablet': {
      'Price': 25,
      'RAM': 15,
      'Storage': 15,
      'Battery': 25,
      'Screen Size': 20,
    },
    'Monitor': {
      'Price': 25,
      'Screen Size': 20,
      'Refresh Rate': 15,
      'Resolution': 20,
      'Panel': 20,
    },
    'Gaming PC': {
      'Price': 20,
      'RAM': 20,
      'Storage': 15,
      'GPU': 25,
      'CPU Score': 20,
    },
    'Processor': {
      'Price': 25,
      'Cores': 20,
      'Threads': 15,
      'Base Clock': 20,
      'TDP': 20,
    },
    'Graphics Card': {
      'Price': 20,
      'VRAM': 25,
      'CUDA Cores': 20,
      'Boost Clock': 15,
      'TDP': 20,
    },
    'Course': {
      'Price': 30,
      'Rating': 25,
      'Duration': 20,
      'Instructor Experience': 25,
    },
    'Certification': {
      'Price': 30,
      'Industry Recognition': 25,
      'Validity': 25,
      'Preparation Time': 20,
    },
    'Bootcamp': {
      'Price': 30,
      'Rating': 25,
      'Duration': 20,
      'Job Placement': 25,
    },
    'University': {
      'Price': 25,
      'Campus Safety': 15,
      'Student Satisfaction': 25,
      'Job Placement Rate': 35,
    },
    'Training Program': {
      'Price': 30,
      'Rating': 25,
      'Duration': 20,
      'Curriculum Quality': 25,
    },
    'Dress': {
      'Price': 30,
      'Style': 25,
      'Material': 20,
      'Comfort': 15,
      'Durability': 10,
    },
    'Shoes': {
      'Price': 30,
      'Rating': 20,
      'Comfort': 25,
      'Weight': 10,
      'Durability': 15,
    },
    'Accessories': {'Price': 30, 'Material': 20, 'Style': 25, 'Durability': 25},
    'Bags': {
      'Price': 25,
      'Rating': 20,
      'Capacity': 20,
      'Weight': 15,
      'Durability': 20,
    },
    'Jewelry': {'Price': 30, 'Material': 20, 'Style': 25, 'Durability': 25},
    'Outerwear': {
      'Price': 25,
      'Warmth': 20,
      'Water Resistance': 15,
      'Material': 20,
      'Durability': 20,
    },
  };

  /// Equal priority split (percent) for the default criteria of [subcategory].
  ///
  /// Uses the same rule as the "Split evenly" button in Create Decision: whole
  /// percents that add up to 100, and the extra point goes to the criteria in
  /// the order of [criteriaBySubcategory].
  /// `test/template_signature_test.dart` checks that the template migration
  /// for equal priorities uses these exact values.
  static Map<String, double> equalPrioritiesFor(String subcategory) {
    final criteria = criteriaBySubcategory[subcategory];
    if (criteria == null || criteria.isEmpty) return const {};
    final base = 100 ~/ criteria.length;
    final remainder = 100 % criteria.length;
    return {
      for (var i = 0; i < criteria.length; i++)
        criteria[i]: (base + (i < remainder ? 1 : 0)).toDouble(),
    };
  }
}
