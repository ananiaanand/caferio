import re

file_path = r'c:\Caferio\caferio_flutter\lib\features\search\search_screen.dart'

with open(file_path, 'r', encoding='utf-8') as f:
    content = f.read()

# Manual replacements for the generated images
content = re.sub(
    r"'name': 'Crispy Chicken Sando',\s*'price': 180.00,\s*'rating': 4.8,\s*'isVeg': false,\s*'category': 'burgers',\s*'imageUrl': 'https://lh3.googleusercontent.com/aida-public/[^']+',",
    r"'name': 'Crispy Chicken Sando',\n      'price': 180.00,\n      'rating': 4.8,\n      'isVeg': false,\n      'category': 'burgers',\n      'imageUrl': 'assets/images/chicken_sando.png',",
    content
)

content = re.sub(
    r"'name': 'Veggie Supreme Pizza',\s*'price': 240.00,\s*'rating': 4.6,\s*'isVeg': true,\s*'category': 'pizza',\s*'imageUrl': 'https://lh3.googleusercontent.com/aida-public/[^']+',",
    r"'name': 'Veggie Supreme Pizza',\n      'price': 240.00,\n      'rating': 4.6,\n      'isVeg': true,\n      'category': 'pizza',\n      'imageUrl': 'assets/images/veggie_supreme_pizza.png',",
    content
)

content = re.sub(
    r"'name': 'Green Goddess Bowl',\s*'price': 240.00,\s*'rating': 4.7,\s*'isVeg': true,\s*'category': 'salads',\s*'imageUrl': 'https://lh3.googleusercontent.com/aida-public/[^']+',",
    r"'name': 'Green Goddess Bowl',\n      'price': 240.00,\n      'rating': 4.7,\n      'isVeg': true,\n      'category': 'salads',\n      'imageUrl': 'assets/images/green_goddess_bowl.png',",
    content
)

# For all remaining lh3.googleusercontent.com, replace with a random existing image
# Let's rotate through a few
placeholders = [
    "'assets/images/salad1.png'",
    "'assets/images/smash_burger.png'",
    "'assets/images/pizza2.png'",
    "'assets/images/tandoori ckn.jpg'"
]

def replace_with_placeholder(match):
    replace_with_placeholder.counter = getattr(replace_with_placeholder, 'counter', 0)
    res = placeholders[replace_with_placeholder.counter % len(placeholders)]
    replace_with_placeholder.counter += 1
    return res

content = re.sub(r"'https://lh3.googleusercontent.com/aida-public/[^']+'", replace_with_placeholder, content)

with open(file_path, 'w', encoding='utf-8') as f:
    f.write(content)
print("Replaced all broken URLs")
