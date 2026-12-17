# cyl-tab-bar-controller-react-native

CYLTabBarController (iOS) and its Android port as a React Native Fabric component

## Installation


```sh
npm install cyl-tab-bar-controller-react-native
```


## Usage


```js
import { CYLTabBar } from "cyl-tab-bar-controller-react-native";

// ...

<CYLTabBar
  style={{ flex: 1 }}
  items={[
    { title: "Home", image: "system:house", selectedImage: "system:house.fill" },
    { title: "Me", image: "system:person", selectedImage: "system:person.fill" },
  ]}
/>
```


## Contributing

- [Development workflow](CONTRIBUTING.md#development-workflow)
- [Sending a pull request](CONTRIBUTING.md#sending-a-pull-request)
- [Code of conduct](CODE_OF_CONDUCT.md)

## License

MIT

---

Made with [create-react-native-library](https://github.com/callstack/react-native-builder-bob)

`onBottomOverlayInsetChange` (UNVERIFIED): reports the height the bar covers (0 while hidden); use it as a list's bottom content padding.
