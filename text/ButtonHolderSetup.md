# ButtonHolder Setup Guide

## How to Set Up Your ButtonHolder

Your `ButtonHolder` should contain 3 upgrade buttons (or however many you want to support). Each button should have these child nodes:

### Button Structure:
```
ButtonHolder
├── UpgradeButton1
│   ├── NameLabel (Label)
│   ├── DescLabel (Label) 
│   ├── Icon (TextureRect)
│   └── RarityIcon (TextureRect)
├── UpgradeButton2
│   ├── NameLabel (Label)
│   ├── DescLabel (Label)
│   ├── Icon (TextureRect)
│   └── RarityIcon (TextureRect)
└── UpgradeButton3
    ├── NameLabel (Label)
    ├── DescLabel (Label)
    ├── Icon (TextureRect)
    └── RarityIcon (TextureRect)
```

### Node Names:
- **ButtonHolder** - The main container
- **UpgradeButton1, UpgradeButton2, UpgradeButton3** - Individual buttons (any name works)
- **NameLabel** - Shows upgrade name
- **DescLabel** - Shows upgrade description  
- **Icon** - Shows upgrade icon
- **RarityIcon** - Shows rarity indicator

### How It Works:
1. The script finds your `ButtonHolder` node
2. It sets up each button to be clickable
3. When you level up, it populates the buttons with upgrade data
4. Extra buttons are hidden if you have fewer than 3 upgrades
5. Clicking a button selects that upgrade

### Customization:
- You can style the buttons however you want in the scene
- The script will automatically update the text and icons
- You can add more buttons if you want to support more upgrades
- The buttons will automatically scale and position based on your scene setup

