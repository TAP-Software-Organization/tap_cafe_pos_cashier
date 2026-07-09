abstract class Human {
  String name;
  String surname;
  int age;
  double weight;
  double height;
  String gender;
  String nationality;
  String religion;
  String language;

  Human({
    required this.name,
    required this.surname,
    required this.age,
    required this.weight,
    required this.height,
    required this.gender,
    required this.nationality,
    required this.religion,
    required this.language,
  });

  int nameLength() {
    print('Name length: ${name.length}');
    return name.length;
  }

  void sayName() {
    print('My name is $name $surname');
  }

  void sayAge() {
    print('I am $age years old');
  }

  void printYearOfBirth() {
    int year = DateTime.now().year - age;
    print(year);
  }

  void sayWeight() {
    print('I weigh $weight kg');
  }

  void sayHeight() {
    print('I am $height cm tall');
  }
}

class Male extends Human {
  String beardColor;
  bool hasBeard;
  bool isShaving;
  int salary;

  Male({
    required this.salary,
    required this.beardColor,
    required this.hasBeard,
    required this.isShaving,
    required super.name,
    required super.surname,
    required super.age,
    required super.weight,
    required super.height,
    required super.gender,
    required super.nationality,
    required super.religion,
    required super.language,
  });

  @override
  void sayName() {}

  void doWorkout() {
     print('I am doing workout');
  }

  int giveSalary() {
    return salary;
  }
}

class Female extends Human {
  int breastSize;
  bool isPregnant;
  bool hasMakeup;
  List<String> foods;

  Female({
    required this.foods,
    required this.breastSize,
    required this.hasMakeup,
    required this.isPregnant,
    required super.name,
    required super.surname,
    required super.age,
    required super.weight,
    required super.height,
    required super.gender,
    required super.nationality,
    required super.religion,
    required super.language,
  });

  String giveBestFood() {
    return foods.first;
  }
}
